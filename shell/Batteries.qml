// The laptop's battery and those of mouse, keyboard, headphones: levels, and a word in time.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root
    readonly property var laptop: UPower.displayDevice.isLaptopBattery ? UPower.displayDevice : null
    // Mouse, keyboard, headphones: everything with a battery that does not run this computer.
    readonly property var extras: UPower.devices.values.filter(d => d.ready && !d.powerSupply && d.isPresent && d.type !== UPowerDeviceType.LinePower && d.percentage > 0)
    readonly property var mouse: extras.find(d => d.type === UPowerDeviceType.Mouse || d.type === UPowerDeviceType.Touchpad) ?? null

    readonly property string mode: PowerProfiles.profile === PowerProfile.PowerSaver ? "save" : PowerProfiles.profile === PowerProfile.Performance ? "fast" : ""

    function charging(d) { return d.state === UPowerDeviceState.Charging || d.state === UPowerDeviceState.FullyCharged || d.state === UPowerDeviceState.PendingCharge; }
    function percent(d) { return Math.round(d.percentage * 100); }
    function low(d) { return !charging(d) && percent(d) <= (d === laptop ? 20 : 15); }
    function hours(seconds) { return Math.floor(seconds / 3600) + ":" + String(Math.floor(seconds / 60) % 60).padStart(2, "0") + " " + L.t("h"); }

    // Each step is told once, until the battery is charged again.
    property var told: ({})
    function look() {
        const list = extras.map(d => [d.nativePath, d.model || L.t("A device"), d, [15, 5]]);
        if (laptop?.ready)
            list.push(["laptop", L.t("The laptop"), laptop, [20, 10, 5]]);
        for (const [key, name, d, steps] of list) {
            const now = percent(d);
            if (charging(d) || now > steps[0] + 5) {
                delete told[key];
                continue;
            }
            const step = steps.filter(s => now <= s).pop();
            if (step === undefined || step >= (told[key] ?? 101))
                continue;
            told[key] = step;
            const last = key === "laptop" && step <= 10;
            Quickshell.execDetached(["notify-send", "-a", "Avola", "-u", last ? "critical" : "normal", L.t("%1: battery at %2 %", name, now),
                key !== "laptop" ? L.t("Time to charge it.") : last ? L.t("Plug it in now, or save your work.") : L.t("Plug it in soon.")]);
        }
    }
    Timer { running: true; repeat: true; interval: 30000; onTriggered: root.look() }
}
