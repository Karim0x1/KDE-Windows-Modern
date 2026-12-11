#!/usr/bin/env python3
"""A disposable media player for live tests: a window and an MPRIS player
(org.mpris.MediaPlayer2.wmtest) in one process, so the taskbar ties the
two together by PID, as it does for a real player.

It plays nothing. Play, Pause, Next and Previous change its state and are
printed on stdout ("MPRIS Play" …), so a test can check that a button
reached it. Track "Test Track" by "Windows Modern"; it can go back but has
no next track, as Groove with one file.

Usage: tests/e2e/mprisplayer.py [--title TITLE]
"""
import argparse
import sys

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
import gi

gi.require_version("Gtk", "4.0")
from gi.repository import GLib, Gtk  # noqa: E402

BUS = "org.mpris.MediaPlayer2.wmtest"
PATH = "/org/mpris/MediaPlayer2"
ROOT = "org.mpris.MediaPlayer2"
PLAYER = "org.mpris.MediaPlayer2.Player"
PROPS = "org.freedesktop.DBus.Properties"


class Player(dbus.service.Object):
    def __init__(self, bus):
        super().__init__(dbus.service.BusName(BUS, bus), PATH)
        self.status = "Playing"

    def props(self, interface):
        if interface == ROOT:
            return {"Identity": "WM Test Player", "CanQuit": False, "CanRaise": False,
                    "HasTrackList": False, "SupportedUriSchemes": dbus.Array([], "s"),
                    "SupportedMimeTypes": dbus.Array([], "s"), "DesktopEntry": ""}
        return {"PlaybackStatus": self.status, "CanControl": True, "CanPlay": True, "CanPause": True,
                "CanGoNext": False, "CanGoPrevious": True, "CanSeek": False, "Rate": 1.0,
                "Volume": 1.0, "Position": dbus.Int64(0),
                "Metadata": dbus.Dictionary({"mpris:trackid": dbus.ObjectPath("/wmtest/track/1"),
                                             "xesam:title": "Test Track",
                                             "xesam:artist": dbus.Array(["Windows Modern"], "s"),
                                             "mpris:length": dbus.Int64(240_000_000)}, "sv")}

    @dbus.service.method(PROPS, in_signature="ss", out_signature="v")
    def Get(self, interface, name):
        return self.props(interface)[name]

    @dbus.service.method(PROPS, in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        return self.props(interface)

    @dbus.service.method(PROPS, in_signature="ssv")
    def Set(self, interface, name, value):
        pass

    @dbus.service.signal(PROPS, signature="sa{sv}as")
    def PropertiesChanged(self, interface, changed, invalidated):
        pass

    def set_status(self, status):
        self.status = status
        self.PropertiesChanged(PLAYER, {"PlaybackStatus": status}, [])

    def note(self, what):
        print("MPRIS " + what, flush=True)

    @dbus.service.method(PLAYER)
    def Play(self):
        self.note("Play")
        self.set_status("Playing")

    @dbus.service.method(PLAYER)
    def Pause(self):
        self.note("Pause")
        self.set_status("Paused")

    @dbus.service.method(PLAYER)
    def PlayPause(self):
        self.Pause() if self.status == "Playing" else self.Play()

    @dbus.service.method(PLAYER)
    def Stop(self):
        self.note("Stop")
        self.set_status("Stopped")

    @dbus.service.method(PLAYER)
    def Next(self):
        self.note("Next")

    @dbus.service.method(PLAYER)
    def Previous(self):
        self.note("Previous")

    @dbus.service.method(ROOT)
    def Raise(self):
        pass

    @dbus.service.method(ROOT)
    def Quit(self):
        pass


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--title", default="WM Test Player — Test Track")
    args = parser.parse_args()

    DBusGMainLoop(set_as_default=True)
    player = Player(dbus.SessionBus())  # noqa: F841 (kept alive)

    app = Gtk.Application(application_id="org.windowsmodern.MprisTestPlayer")

    def activate(application):
        window = Gtk.ApplicationWindow(application=application, title=args.title)
        window.set_default_size(640, 400)
        window.set_child(Gtk.Label(label="Windows Modern media test player"))
        window.present()
        print("READY", flush=True)

    app.connect("activate", activate)
    sys.exit(app.run([]))


if __name__ == "__main__":
    GLib.set_prgname("mprisplayer")
    main()
