// The Start menu's Windows 10 look (docs/STYLE.md "Start Menu"): the rail
// (SideBar.qml) and the favourite tiles (FavoriteList.qml). The launcher's
// behaviour is Karim's W10 launcher, unchanged; its own harnesses
// (plasma/applets/w10-launcher/tests, when present) check it.

import QtQuick
import QtTest
import org.kde.kirigami as Kirigami
import "../../plasma/applets/org.kde.windowsmodern.startmenu/contents/ui" as Launcher
import "../../plasma/applets/org.kde.windowsmodern.startmenu/contents/ui/win10" as Win10

Item {
    id: root
    width: 360
    height: 640

    ListModel {
        id: favorites
        property var launched: []
        function trigger(row, actionId, argument) {
            launched.push(get(row).display);
            return true;
        }
        function moveRow(from, to) { move(from, to, 1); }
        ListElement { display: "Firefox"; decoration: "firefox"; favoriteId: "firefox.desktop"; url: "" }
        ListElement { display: "Dolphin"; decoration: "system-file-manager"; favoriteId: "dolphin.desktop"; url: "" }
        ListElement { display: "Konsole"; decoration: "utilities-terminal"; favoriteId: "konsole.desktop"; url: "" }
    }

    Win10.Style {
        id: colours
    }

    Component {
        id: listHighlight
        Win10.ListHighlight {}
    }

    Launcher.SideBar {
        id: rail
        height: parent.height
        width: implicitWidth
        z: 1
    }

    Launcher.FavoriteList {
        id: tiles
        x: 52
        width: preferredColumnWidth
        height: parent.height
        favoritesModel: favorites
    }

    TestCase {
        name: "StartMenuLook"
        when: windowShown

        function init() {
            rail.reset();
            tryCompare(rail.powerButtonItem, "width", 48);
            rail.userButtonVisible = true;
            rail.downloadsButtonVisible = true;
            for (const n of ["documents", "music", "pictures", "videos", "network"]) {
                rail[n + "ButtonVisible"] = false;
            }
            tiles.cellSize = 52;
            wait(50);
        }

        // Kirigami.Theme reads black in an invisible item: the style must
        // see the theme (an accent, and text matching the theme's).
        function test_styleReadsTheTheme() {
            verify(!Qt.colorEqual(colours.accent, "black"), "accent " + colours.accent);
            compare(colours.dark, Kirigami.Theme.textColor.hslLightness > 0.5);
            compare(Qt.colorEqual(colours.text, "white"), colours.dark);
        }

        function test_railButtons() {
            compare(rail.width, 48);
            for (const b of [rail.userButtonItem, rail.downloadsButtonItem, rail.homeButtonItem,
                             rail.settingsButtonItem, rail.powerButtonItem]) {
                compare(b.width, 48);
                compare(b.height, 48);
            }
            // Windows 10's order: the account first in the group at the bottom,
            // the power button last.
            const bottom = rail.powerButtonItem.mapToItem(rail, 0, 0).y + 48;
            compare(bottom, rail.height);
            compare(rail.userButtonItem.mapToItem(rail, 0, 0).y + 48,
                    rail.downloadsButtonItem.mapToItem(rail, 0, 0).y);
        }

        // The glyphs are the icon theme's, asked for by their standard names.
        function test_glyphsAreThemeIcons() {
            compare(rail.powerButtonItem.glyph, "system-shutdown-symbolic");
            compare(rail.settingsButtonItem.glyph, "preferences-system-symbolic");
            compare(powerMenu().entries.map(e => e.glyph),
                    ["system-suspend-symbolic", "system-shutdown-symbolic", "system-reboot-symbolic"]);
            compare(rail.userMenuItem.entries.map(e => e.glyph),
                    ["preferences-system-users-symbolic", "system-lock-screen-symbolic", "system-log-out-symbolic"]);
        }

        // Windows 10's folders, each an option (off by default), in its
        // order, with the icon theme's place glyphs.
        function test_folderButtons() {
            const names = ["documents", "music", "pictures", "videos", "network"];
            for (const n of names) {
                verify(!rail[n + "ButtonItem"].visible, n + " is off by default");
                rail[n + "ButtonVisible"] = true;
            }
            const order = [rail.userButtonItem, rail.documentsButtonItem, rail.downloadsButtonItem,
                           rail.musicButtonItem, rail.picturesButtonItem, rail.videosButtonItem,
                           rail.networkButtonItem, rail.homeButtonItem, rail.settingsButtonItem,
                           rail.powerButtonItem];
            wait(50); // the column lays itself out again
            for (let i = 1; i < order.length; i++) {
                compare(order[i].mapToItem(rail, 0, 0).y, order[i - 1].mapToItem(rail, 0, 0).y + 48, "button " + i);
            }
            compare([rail.homeButtonItem, rail.documentsButtonItem, rail.musicButtonItem, rail.picturesButtonItem,
                     rail.videosButtonItem, rail.networkButtonItem].map(b => b.glyph),
                    ["user-home-symbolic", "folder-documents-symbolic", "folder-music-symbolic",
                     "folder-pictures-symbolic", "folder-videos-symbolic", "network-workgroup-symbolic"]);
            compare(rail.networkButtonItem.location, "remote:/");
        }

        function test_railToggles() {
            rail.downloadsButtonVisible = false;
            rail.userButtonVisible = false;
            verify(!rail.downloadsButtonItem.visible && !rail.userButtonItem.visible);
            verify(rail.powerButtonItem.visible);
        }

        function test_railOpensOverTheList() {
            rail.expanded = true;
            tryCompare(rail.powerButtonItem, "width", 256);
            compare(rail.width, 48, "the rail's slot keeps its width");
            rail.collapse();
            tryCompare(rail.powerButtonItem, "width", 48);
        }

        // Windows 10's rail menus (measured in the VM): 258 px wide, three
        // 32 px rows, 4 px above their button, from the rail's left edge.
        function test_railMenus_data() {
            return [
                { tag: "power", button: rail.powerButtonItem, popup: rail.powerMenuItem },
                { tag: "account", button: rail.userButtonItem, popup: rail.userMenuItem }
            ];
        }
        function test_railMenus(data) {
            mouseClick(data.button);
            tryCompare(data.popup, "opened", true);
            compare(data.popup.width, 258);
            compare(data.popup.height, 3 * 32 + 12);
            const p = data.popup.contentItem.mapToItem(rail, 0, 0);
            compare(p.x, 0);
            compare(p.y + data.popup.height + 4, data.button.mapToItem(rail, 0, 0).y);
            data.popup.close();
            tryCompare(data.popup, "visible", false);
        }

        // The account opens its menu instead of the account settings: those
        // are its first row.
        function test_accountMenu() {
            compare(rail.userMenuItem.entries.map(e => e.action ?? "run"),
                    ["run", "lock-screen", "logout"]);
            mouseClick(rail.userButtonItem);
            tryCompare(rail.userMenuItem, "opened", true);
            mouseClick(rail.userButtonItem);
            tryCompare(rail.userMenuItem, "visible", false);
        }

        // The applications list and the search results light their rows
        // alike: hovered, then pressed.
        function test_listHighlight() {
            const h = createTemporaryObject(listHighlight, root, { width: 100, height: 32 });
            verify(!h.visible);
            h.lit = true;
            verify(h.visible);
            verify(Qt.colorEqual(h.color, colours.listHover));
            h.pressed = true;
            verify(Qt.colorEqual(h.color, colours.pressed));
        }

        function powerMenu() {
            return rail.powerMenuItem;
        }

        // A click on Power toggles its menu; the open rail stays open.
        function test_powerButtonToggles() {
            const popup = powerMenu();
            rail.expanded = true;
            tryCompare(rail.powerButtonItem, "width", 256);
            mouseClick(rail.powerButtonItem, 20, 24);
            tryCompare(popup, "opened", true);
            verify(rail.expanded, "Power leaves the rail open");
            mouseClick(rail.powerButtonItem, 20, 24);
            tryCompare(popup, "visible", false);
        }

        // Closing the launcher closes the menu: it is not open next time.
        function test_resetClosesPowerMenu() {
            const popup = powerMenu();
            mouseClick(rail.powerButtonItem, 20, 24);
            tryCompare(popup, "opened", true);
            rail.reset();
            tryCompare(popup, "visible", false);
            verify(!rail.expanded);
        }

        function test_tileSizes() {
            const sizes = [[52, 48, 24, false, 6], [104, 100, 32, true, 3], [208, 204, 48, true, 2]];
            for (const [cell, side, icon, named, columns] of sizes) {
                tiles.cellSize = cell;
                wait(20);
                const t = tiles.gridView.itemAtIndex(0);
                verify(t !== null);
                compare(t.width, side);
                compare(t.height, side);
                compare(t.iconSize, icon);
                compare(t.labelVisible, named);
                compare(tiles.preferredColumns, columns);
            }
        }

        // The open rail covers the list (here the tiles): neither its
        // empty part nor its buttons let a click through to what is under.
        function test_openRailTakesClicks() {
            tiles.cellSize = 208; // the first tile spans x 52-256, y 0-204
            wait(20);
            favorites.launched = [];
            rail.expanded = true;
            tryCompare(rail.powerButtonItem, "width", 256);
            mouseClick(rail, 150, 120); // the rail's empty part
            compare(favorites.launched, [], "a click on the empty rail");
            verify(rail.expanded);
            mouseClick(rail, 150, 24); // the menu button: closes the rail
            compare(favorites.launched, [], "a click on a rail button");
            verify(!rail.expanded);
            tryCompare(rail.powerButtonItem, "width", 48);
        }

        function test_tileLaunches() {
            favorites.launched = [];
            const t = tiles.gridView.itemAtIndex(1);
            mouseClick(t, 10, 10);
            compare(favorites.launched, ["Dolphin"]);
        }
    }
}
