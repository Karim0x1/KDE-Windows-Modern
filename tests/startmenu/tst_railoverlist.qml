// The Start menu's applications list with the rail over it: its rows'
// hover and press, and the wheel over the open rail must not scroll it. The real rail and the real list row,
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

        // Windows 10's list row: lit while hovered, more while pressed, its
        // icon and name shrunk to 98% (measured in the VM).
        function test_rowHoverAndPress() {
            const row = list.itemAtIndex(2);
            // The row's highlight (win10/ListHighlight.qml) and its content.
            const band = row.children.find(c => c.lit !== undefined);
            const content = row.children.find(c => c.displayName !== undefined);
            mouseMove(row, 100, row.height / 2);
            tryVerify(() => band.visible);
            verify(Qt.colorEqual(band.color, w10Colors.listHover));
            compare(content.scale, 1);
            mousePress(row, 100, row.height / 2);
            verify(Qt.colorEqual(band.color, w10Colors.pressed));
            compare(content.scale, 0.98);
            mouseMove(row, 100, -40); // off the row: let go, as on Windows
            compare(content.scale, 1);
            mouseRelease(row, 100, -40);
            mouseMove(top, 499, 639);
            tryVerify(() => !band.visible);
        }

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
