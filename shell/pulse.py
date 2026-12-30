# The values for the meters and for PULSE, one JSON line a second, read straight from
# the kernel. No program is started. "open" on the input adds what only the opened
# panel shows, "closed" takes it away again.
import fcntl
import json
import os
import re
import select
import socket
import struct
import sys
import time
from pathlib import Path

PAGE = os.sysconf("SC_PAGE_SIZE")
TICKS = os.sysconf("SC_CLK_TCK")
SECTOR = 512


def read(path):
    try:
        return Path(path).read_text().strip()
    except (OSError, UnicodeDecodeError):
        return ""


def number(path, share=1):
    text = read(path)
    return float(text) / share if re.fullmatch(r"-?\d+", text) else None


def temperature_file():
    for folder in Path("/sys/class/hwmon").glob("hwmon*"):
        if read(folder / "name") in ("k10temp", "coretemp", "zenpower", "cpu_thermal"):
            return folder / "temp1_input"
    return None


def system_disk():
    """The whole disk behind the system: a name like nvme0n1."""
    sources = {}
    for line in read("/proc/self/mountinfo").splitlines():
        left, right = line.split(" - ", 1)
        sources[left.split()[4]] = right.split()[1]
    for place in ("/sysroot", "/var", "/"):
        source = sources.get(place, "")
        if source.startswith("/dev/"):
            name = os.path.basename(os.path.realpath(source))
            break
    else:
        return ""
    while True:         # through encryption, then from the partition to its disk
        folder = Path("/sys/class/block") / name
        below = sorted(p.name for p in folder.glob("slaves/*"))
        if below:
            name = below[0]
        elif (folder / "partition").exists():
            name = folder.resolve().parent.name
        else:
            return name if folder.exists() else ""


def graphics_name(device):
    ids = [read(device / f)[2:] for f in ("vendor", "device")]
    vendor = {"1002": "AMD graphics", "8086": "Intel graphics", "10de": "NVIDIA graphics"}.get(ids[0], "Graphics")
    try:
        with open("/usr/share/hwdata/pci.ids", errors="replace") as names:
            inside = False
            for line in names:
                if line.startswith(ids[0]):
                    inside = True
                elif inside and line.startswith("\t" + ids[1]):
                    found = line.strip().split(None, 1)[1]
                    short = re.search(r"\[([^\]]+)\]$", found)
                    return short.group(1) if short else found
                elif inside and line[:1] not in "\t#\n":
                    break
    except OSError:
        pass
    return vendor


def graphics_cards():
    found = []
    for card in sorted(Path("/sys/class/drm").glob("card[0-9]*")):
        device = card / "device"
        if re.fullmatch(r"card\d+", card.name) and (device / "gpu_busy_percent").exists():
            found.append({"device": device, "name": graphics_name(device), "sensor": next(iter(device.glob("hwmon/hwmon*")), None)})
    return found[:4]


def graphics(card):
    device, sensor = card["device"], card["sensor"]
    # A sleeping card is left asleep.
    if read(device / "power/runtime_status") == "suspended":
        return {"name": card["name"], "asleep": True}
    values = {"name": card["name"], "usage": number(device / "gpu_busy_percent"),
              "vram": number(device / "mem_info_vram_used"), "vramTotal": number(device / "mem_info_vram_total")}
    if sensor:
        values["temp"] = number(sensor / "temp1_input", 1000)
        values["power"] = number(sensor / "power1_average", 1e6) or number(sensor / "power1_input", 1e6)
        values["mhz"] = number(sensor / "freq1_input", 1e6)
    return {k: v for k, v in values.items() if v is not None}


def processor():
    lines = {}
    for line in read("/proc/stat").splitlines():
        if not line.startswith("cpu"):
            break
        name, *parts = line.split()
        parts = [int(p) for p in parts[:8]]
        lines[name] = (sum(parts), parts[3] + parts[4])
    return lines


def busy(now, last):
    total = now[0] - last[0]
    return max(0, min(100, 100 * (1 - (now[1] - last[1]) / total))) if total > 0 else 0


def memory():
    m = {k: int(v.split()[0]) * 1024 for k, v in (line.split(":", 1) for line in read("/proc/meminfo").splitlines())}
    used = m["MemTotal"] - m["MemAvailable"]
    result = {"mem": 100 * used / m["MemTotal"], "memUsed": used, "memTotal": m["MemTotal"], "cached": m["Cached"] + m["Buffers"]}
    if m["SwapTotal"]:
        result["swapUsed"] = m["SwapTotal"] - m["SwapFree"]
        result["swapTotal"] = m["SwapTotal"]
    return result


def network():
    down = up = 0
    for line in read("/proc/net/dev").splitlines()[2:]:
        name, rest = line.split(":", 1)
        # Only real devices: what runs through bridges and tunnels would count twice.
        if (Path("/sys/class/net") / name.strip() / "device").exists():
            parts = rest.split()
            down, up = down + int(parts[0]), up + int(parts[8])
    return down, up


def disk_bytes(disk):
    for line in read("/proc/diskstats").splitlines():
        parts = line.split()
        if parts[2] == disk:
            return int(parts[5]) * SECTOR, int(parts[9]) * SECTOR
    return 0, 0


def connection():
    """The connection in use and its address."""
    for line in read("/proc/net/route").splitlines()[1:]:
        name, target, gateway, *_ = line.split()
        if target == "00000000":
            result = {"net": name, "router": socket.inet_ntoa(struct.pack("<L", int(gateway, 16)))}
            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
                try:
                    answer = fcntl.ioctl(s.fileno(), 0x8915, struct.pack("256s", name.encode()[:15]))
                    result["address"] = socket.inet_ntoa(answer[20:24])
                except OSError:
                    pass
            return result
    return {}


def battery():
    for b in sorted(Path("/sys/class/power_supply").glob("BAT*")):
        volts = number(b / "voltage_now", 1e6) or 0
        watt_hours = lambda what: number(b / f"energy_{what}", 1e6) or (number(b / f"charge_{what}", 1e6) or 0) * volts
        watts = number(b / "power_now", 1e6) or (number(b / "current_now", 1e6) or 0) * volts
        return {"percent": number(b / "capacity") or 0, "state": read(b / "status"), "watts": abs(watts), "now": watt_hours("now"),
                "full": watt_hours("full"), "design": watt_hours("full_design"), "cycles": number(b / "cycle_count") or 0}
    return None


class Programs:
    """What every program uses, added up by name."""
    def __init__(self):
        self.last, self.when = {}, 0

    def look(self):
        now, seen, cpu, mem, disk = time.monotonic(), {}, {}, {}, {}
        for pid in filter(str.isdigit, os.listdir("/proc")):
            try:
                with open(f"/proc/{pid}/stat") as f:
                    text = f.read()
                with open(f"/proc/{pid}/statm") as f:
                    _, resident, shared, *_ = map(int, f.read().split())
            except (OSError, ValueError):
                continue        # it has just ended
            name = text[text.index("(") + 1:text.rindex(")")]
            rest = text[text.rindex(")") + 2:].split()
            ticks = int(rest[11]) + int(rest[12])
            try:                # only told for your own programs
                with open(f"/proc/{pid}/io") as f:
                    io = dict(line.split(": ") for line in f.read().splitlines())
                moved = int(io["read_bytes"]) + int(io["write_bytes"])
            except (OSError, ValueError, KeyError):
                moved = None
            seen[pid] = (ticks, moved, rest[19])
            mem[name] = mem.get(name, 0) + (resident - shared) * PAGE
            was = self.last.get(pid)
            if was and was[2] == rest[19] and now > self.when:
                cpu[name] = cpu.get(name, 0) + 100 * (ticks - was[0]) / TICKS / (now - self.when) / os.cpu_count()
                if moved is not None and was[1] is not None:
                    disk[name] = disk.get(name, 0) + (moved - was[1]) / (now - self.when)
        self.last, self.when = seen, now
        best = lambda values, least: [[n, v] for n, v in sorted(values.items(), key=lambda p: -p[1])[:8] if v >= least]
        return {"topCpu": best(cpu, 0.05), "topMem": best(mem, 1), "topDisk": best(disk, 1)}


def main():
    temp_file, disk, cards, programs = temperature_file(), system_disk(), graphics_cards(), Programs()
    size = number(f"/sys/class/block/{disk}/size") if disk else None
    fixed = {"disk": disk, "diskSize": (size or 0) * SECTOR,
             "cpuName": next((l.split(":", 1)[1].strip() for l in read("/proc/cpuinfo").splitlines() if l.startswith("model name")), "")}
    last_cpu, last_net, last_disk, last_time = processor(), network(), disk_bytes(disk), time.monotonic()
    opened, slow, count = False, {}, 0
    due = last_time + 1
    while True:
        # Wait for the next second, or for a word from the shell.
        while (left := due - time.monotonic()) > 0:
            if select.select([sys.stdin], [], [], left)[0]:
                word = sys.stdin.readline()
                if not word:
                    return      # the shell is gone
                opened = word.strip() == "open"
                if opened:
                    programs.look()
                    count = 0
        # After sleep: go on from now, not from then.
        due = max(due + 1, time.monotonic() + 0.5)
        now = time.monotonic()
        span = max(0.1, now - last_time)
        cpu, net, moved = processor(), network(), disk_bytes(disk)
        rate = lambda a, b: max(0, (a - b) / span)
        line = {"cpu": busy(cpu["cpu"], last_cpu["cpu"]), "down": rate(net[0], last_net[0]), "up": rate(net[1], last_net[1]),
                "read": rate(moved[0], last_disk[0]), "write": rate(moved[1], last_disk[1]), **memory()}
        if count % 2 == 0:
            slow["temp"] = number(temp_file, 1000) if temp_file else None
            slow["gpus"] = [graphics(c) for c in cards]
        if opened:
            if count % 2 == 0:
                clocks = [number(f"/sys/devices/system/cpu/cpu{n}/cpufreq/scaling_cur_freq", 1000) for n in range(os.cpu_count())]
                known = [c for c in clocks if c]
                slow["mhz"], slow["clocks"] = (sum(known) / len(known) if known else None), clocks
                if count:
                    slow.update(programs.look())
            if count % 5 == 0:
                slow["battery"] = battery()
                slow.pop("address", None)
                slow.update({"net": "", **connection()})
            if count % 10 == 0:
                room = os.statvfs("/var")
                slow["diskFree"], slow["diskTotal"] = room.f_bavail * room.f_frsize, room.f_blocks * room.f_frsize
            line["cores"] = [busy(v, last_cpu[k]) for k, v in cpu.items() if k != "cpu" and k in last_cpu]
            line["received"], line["sent"] = net
            line.update(fixed)
            line.update(slow)
        else:
            line["temp"], line["gpus"] = slow["temp"], slow["gpus"]
        last_cpu, last_net, last_disk, last_time = cpu, net, moved, now
        count += 1
        print(json.dumps({k: round(v, 2) if isinstance(v, float) else v for k, v in line.items()}), flush=True)


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, BrokenPipeError):
        pass
