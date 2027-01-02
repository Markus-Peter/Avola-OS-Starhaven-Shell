#!/usr/bin/python3
"""Answers Bluetooth's questions when a device pairs.

Without such an agent BlueZ refuses nearly every new device. Questions go to the shell as
JSON lines, answers come back as lines: "yes <id>", "no <id>" or "text <id> <code>".
"""
import json
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

PATH = "/org/avola/BluetoothAgent"
XML = """<node><interface name="org.bluez.Agent1">
<method name="Release"/><method name="Cancel"/>
<method name="RequestPinCode"><arg type="o" direction="in"/><arg type="s" direction="out"/></method>
<method name="DisplayPinCode"><arg type="o" direction="in"/><arg type="s" direction="in"/></method>
<method name="RequestPasskey"><arg type="o" direction="in"/><arg type="u" direction="out"/></method>
<method name="DisplayPasskey"><arg type="o" direction="in"/><arg type="u" direction="in"/><arg type="q" direction="in"/></method>
<method name="RequestConfirmation"><arg type="o" direction="in"/><arg type="u" direction="in"/></method>
<method name="RequestAuthorization"><arg type="o" direction="in"/></method>
<method name="AuthorizeService"><arg type="o" direction="in"/><arg type="s" direction="in"/></method>
</interface></node>"""

bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
waiting = {}  # id -> (kind, invocation)
count = 0


def tell(**what):
    print(json.dumps(what), flush=True)


def ask(kind, device, invocation, code=""):
    global count
    count += 1
    waiting[count] = (kind, invocation)
    tell(event="ask", id=count, kind=kind, device=device, code=code)


def refuse(invocation, error="Rejected"):
    invocation.return_dbus_error("org.bluez.Error." + error, "refused")


def drop():
    for _, invocation in waiting.values():
        refuse(invocation, "Canceled")
    waiting.clear()
    tell(event="end")


def called(_bus, _sender, _path, _interface, method, args, invocation):
    args = args.unpack()
    if method in ("Cancel", "Release"):
        drop()
        invocation.return_value(None)
    elif method == "RequestConfirmation":
        ask("compare", args[0], invocation, f"{args[1]:06d}")
    elif method in ("RequestAuthorization", "AuthorizeService"):
        ask("allow", args[0], invocation)
    elif method == "RequestPinCode":
        ask("pin", args[0], invocation)
    elif method == "RequestPasskey":
        ask("passkey", args[0], invocation)
    else:  # a code to type on the new keyboard
        code = args[1] if method == "DisplayPinCode" else f"{args[1]:06d}"
        tell(event="show", device=args[0], code=code)
        invocation.return_value(None)


def answered(channel, _condition):
    line = channel.readline()
    if not line:  # the shell is gone
        loop.quit()
        return False
    word, _, rest = line.strip().partition(" ")
    number, _, text = rest.partition(" ")
    kind, invocation = waiting.pop(int(number) if number.isdigit() else 0, (None, None))
    if not invocation:
        return True
    if word == "yes" and kind in ("allow", "compare"):
        invocation.return_value(None)
    elif word == "text" and kind == "pin" and 0 < len(text) <= 16:
        invocation.return_value(GLib.Variant("(s)", (text,)))
    elif word == "text" and kind == "passkey" and text.isdigit() and len(text) <= 6:
        invocation.return_value(GLib.Variant("(u)", (int(text),)))
    else:
        refuse(invocation)
    return True


def register(*_):
    """Also after every restart of the Bluetooth service."""
    def call(method, args, then):
        def done(source, result):
            try:
                source.call_finish(result)
                then()
            except GLib.Error as error:
                tell(event="trouble", text=error.message)
        bus.call("org.bluez", "/org/bluez", "org.bluez.AgentManager1", method, args, None,
                 Gio.DBusCallFlags.NONE, 10000, None, done)
    call("RegisterAgent", GLib.Variant("(os)", (PATH, "KeyboardDisplay")),
         lambda: call("RequestDefaultAgent", GLib.Variant("(o)", (PATH,)), lambda: tell(event="ready")))


def gone(*_):
    drop()
    tell(event="gone")


loop = GLib.MainLoop()
bus.register_object(PATH, Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], called, None, None)
Gio.bus_watch_name_on_connection(bus, "org.bluez", Gio.BusNameWatcherFlags.NONE, register, gone)
GLib.io_add_watch(sys.stdin, GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, answered)
loop.run()
