// The Start menu's open rail lies over the applications list: the wheel
// over it must not scroll the list. The real rail and the real list row,
// laid out as in main.qml (the rail first, z 10).

import QtQuick
import QtQuick.Layouts
import QtTest
import "../../plasma/applets/org.kde.windowsmodern.startmenu/contents/ui" as Launcher
import "../../plasma/applets/org.kde.windowsmodern.startmenu/contents/ui/win10" as Win10

Item {
    id: top
    width: 500
    height: 640

    Win10.Style {
        id: w10Colors
    }

    ListModel {
        id: apps
        Component.onCompleted: {
            for (let i = 0; i < 40; i++) {
                append({ display: "App " + i, decoration: "firefox", url: "", description: "" });
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 4

        Launcher.SideBar {
            id: rail
            z: 10
            Layout.fillHeight: true
            Layout.preferredWidth: 48
            Layout.minimumWidth: 48
            Layout.maximumWidth: 48
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: apps
            delegate: Launcher.ApplicationListDelegate {}
        }
    }

    TestCase {
        name: "RailOverList"
        when: windowShown

        function test_wheelOverOpenRail() {
            rail.expanded = true;
            tryCompare(rail.powerButtonItem, "width", 256);
            mouseWheel(top, 150, 120, 0, -240);
            wait(300);
            compare(list.contentY, 0, "the list scrolled under the open rail");
            rail.collapse();
            tryCompare(rail.powerButtonItem, "width", 48);
        }
    }
}
