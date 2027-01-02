#!/usr/bin/python3
"""Programs that play a video ask here to keep the screen on (org.freedesktop.ScreenSaver).

Firefox asks through the portal, which passes it on to this name; others ask directly.
Prints how many requests hold at the moment, one number per line, for Idle.qml.
"""
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

NAME = "org.freedesktop.ScreenSaver"
XML = """<node><interface name="org.freedesktop.ScreenSaver">
<method name="Inhibit"><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="u" direction="out"/></method>
<method name="UnInhibit"><arg type="u" direction="in"/></method>
<method name="GetActive"><arg type="b" direction="out"/></method>
</interface></node>"""

bus = Gio.bus_get_sync(Gio.BusType.SESSION)
holds = {}    # cookie -> who asked
watches = {}  # who asked -> watch, to notice when the program is gone
count = 0


def tell():
    print(len(holds), flush=True)


def gone(_bus, sender):
    Gio.bus_unwatch_name(watches.pop(sender))
    for cookie in [c for c, s in holds.items() if s == sender]:
        del holds[cookie]
    tell()


def called(_bus, sender, _path, _interface, method, args, invocation):
    global count
    if method == "Inhibit":
        count += 1
        holds[count] = sender
        if sender not in watches:
            watches[sender] = Gio.bus_watch_name_on_connection(
                bus, sender, Gio.BusNameWatcherFlags.NONE, None, gone)
        invocation.return_value(GLib.Variant("(u)", (count,)))
        tell()
    elif method == "UnInhibit":
        cookie = args.unpack()[0]
        if holds.get(cookie) == sender:  # nobody ends the request of another program
            del holds[cookie]
            tell()
        invocation.return_value(None)
    else:
        invocation.return_value(GLib.Variant("(b)", (False,)))


def ended(*_):
    loop.quit()
    return False


loop = GLib.MainLoop()
interface = Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0]
for path in ("/org/freedesktop/ScreenSaver", "/ScreenSaver"):
    bus.register_object(path, interface, called, None, None)
Gio.bus_own_name_on_connection(bus, NAME, Gio.BusNameOwnerFlags.NONE, None, ended)
GLib.io_add_watch(sys.stdin, GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, ended)  # the shell is gone
tell()
loop.run()
