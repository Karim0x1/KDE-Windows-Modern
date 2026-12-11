// Rendered by tests/kvantum/render.py: Qt Widgets controls (as in Dolphin or
// Kate) drawn by Kvantum with a copy of the Windows Modern theme, at rest,
// hovered and pressed. Saves one PNG per state in the working directory.
#include <QActionGroup>
#include <QApplication>
#include <QCheckBox>
#include <QComboBox>
#include <QGridLayout>
#include <QLineEdit>
#include <QListWidget>
#include <QMenu>
#include <QMenuBar>
#include <QGroupBox>
#include <QVBoxLayout>
#include <QProgressBar>
#include <QPushButton>
#include <QRadioButton>
#include <QScrollBar>
#include <QSlider>
#include <QTabBar>
#include <QTabWidget>
#include <QTest>
#include <QToolBar>
#include <QToolButton>
#include <QToolTip>
#include <QSpinBox>
#include <QLabel>
#include <QHeaderView>
#include <QTreeWidget>

static QWidget *window;

static void shot(const QString &name)
{
    QTest::qWait(150);
    window->grab().save(name + QStringLiteral(".png"));
}

static void away()
{
    QTest::mouseMove(window, QPoint(window->width() - 2, window->height() - 2));
}

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    // The repository's icon theme (render.py sets KV_ICONS to icons/), as
    // the session's: offscreen there is no platform theme to name one.
    if (qEnvironmentVariableIsSet("KV_ICONS")) {
        QIcon::setThemeSearchPaths({qEnvironmentVariable("KV_ICONS"), QStringLiteral("/usr/share/icons")});
        QIcon::setThemeName(QStringLiteral("windows-modern"));
    }
    window = new QWidget;
    auto *grid = new QGridLayout(window);
    auto *cancel = new QPushButton(QStringLiteral("Cancel"));
    auto *ok = new QPushButton(QStringLiteral("OK"));
    ok->setDefault(true);
    auto *apply = new QPushButton(QStringLiteral("Apply"));
    apply->setEnabled(false);
    auto *combo = new QComboBox;
    combo->addItems({QStringLiteral("Quick access"), QStringLiteral("This PC")});
    auto *field = new QLineEdit;
    field->setPlaceholderText(QStringLiteral("Search"));
    auto *box = new QCheckBox(QStringLiteral("Hidden"));
    auto *checked = new QCheckBox(QStringLiteral("Read-only"));
    checked->setChecked(true);
    auto *mixed = new QCheckBox(QStringLiteral("Mixed"));
    mixed->setTristate(true);
    mixed->setCheckState(Qt::PartiallyChecked);
    auto *radio = new QRadioButton(QStringLiteral("Same window"));
    auto *radioOn = new QRadioButton(QStringLiteral("New window"));
    radioOn->setChecked(true);
    grid->addWidget(cancel, 0, 0);
    grid->addWidget(ok, 0, 1);
    grid->addWidget(apply, 0, 2);
    grid->addWidget(combo, 1, 0, 1, 3);
    grid->addWidget(field, 2, 0, 1, 3);
    grid->addWidget(box, 3, 0);
    grid->addWidget(checked, 3, 1);
    grid->addWidget(mixed, 3, 2);
    grid->addWidget(radio, 4, 0);
    grid->addWidget(radioOn, 4, 1);
    auto *tabs = new QTabWidget;
    auto *list = new QListWidget;
    for (int i = 1; i <= 30; ++i) {
        list->addItem(QStringLiteral("Item %1").arg(i));
    }
    list->addItem(QStringLiteral("A long item that needs the list to scroll sideways as well, which it does when it is this long"));
    list->setCurrentRow(1);
    tabs->addTab(list, QStringLiteral("General"));
    tabs->addTab(new QWidget, QStringLiteral("View"));
    tabs->addTab(new QWidget, QStringLiteral("Search"));
    auto *progress = new QProgressBar;
    progress->setValue(60);
    progress->setTextVisible(false);
    auto *slider = new QSlider(Qt::Horizontal);
    slider->setValue(30);
    grid->addWidget(tabs, 5, 0, 1, 3);
    grid->addWidget(progress, 6, 0, 1, 3);
    grid->addWidget(slider, 7, 0, 1, 3);
    // A toolbar as in Dolphin: "forward" holds its history menu
    // (DelayedPopup), the view mode is a split button (MenuButtonPopup).
    auto *toolBar = new QToolBar;
    auto *toolMenu = new QMenu(toolBar);
    toolMenu->addAction(QStringLiteral("Home"));
    auto *forward = new QToolButton;
    forward->setIcon(window->style()->standardIcon(QStyle::SP_ArrowForward));
    forward->setMenu(toolMenu);
    forward->setPopupMode(QToolButton::DelayedPopup);
    auto *viewMode = new QToolButton;
    viewMode->setIcon(window->style()->standardIcon(QStyle::SP_FileDialogDetailedView));
    viewMode->setMenu(toolMenu);
    viewMode->setPopupMode(QToolButton::MenuButtonPopup);
    // A checked tool button (Dolphin's "Preview").
    auto *preview = new QToolButton;
    preview->setIcon(window->style()->standardIcon(QStyle::SP_FileDialogContentsView));
    preview->setCheckable(true);
    preview->setChecked(true);
    toolBar->addWidget(forward);
    toolBar->addWidget(viewMode);
    toolBar->addWidget(preview);
    grid->addWidget(toolBar, 8, 0, 1, 3);
    // A number field with a unit, as in System Settings' mouse page.
    auto *spin = new QSpinBox;
    spin->setRange(100, 2000);
    spin->setValue(400);
    spin->setSuffix(QStringLiteral(" ms"));
    grid->addWidget(new QLabel(QStringLiteral("Double-click interval:")), 9, 0);
    grid->addWidget(spin, 9, 1);
    // A Details view: column headers, sorted by name (ascending).
    auto *tree = new QTreeWidget;
    tree->setHeaderLabels({QStringLiteral("Name"), QStringLiteral("Date"), QStringLiteral("Type")});
    tree->setRootIsDecorated(false);
    for (const QString &name : {QStringLiteral("Pictures"), QStringLiteral("Camera roll")}) {
        tree->addTopLevelItem(new QTreeWidgetItem({name, QStringLiteral("29/11/2026 20:50"), QStringLiteral("Folder")}));
    }
    tree->setSortingEnabled(true);
    tree->sortByColumn(0, Qt::AscendingOrder);
    tree->setFixedHeight(80);
    grid->addWidget(tree, 10, 0, 1, 3);
    // A group box, as in KDE's settings dialogs.
    auto *groupBox = new QGroupBox(QStringLiteral("Double-click speed"));
    (new QVBoxLayout(groupBox))->addWidget(new QCheckBox(QStringLiteral("Single click opens")));
    grid->addWidget(groupBox, 11, 0, 1, 3);
    // A folder tree, as in Dolphin's Folders panel: one folder open, one
    // closed.
    auto *folders = new QTreeWidget;
    folders->setHeaderHidden(true);
    auto *home = new QTreeWidgetItem(folders, {QStringLiteral("Home")});
    new QTreeWidgetItem(home, {QStringLiteral("Documents")});
    auto *root = new QTreeWidgetItem(folders, {QStringLiteral("Root")});
    new QTreeWidgetItem(root, {QStringLiteral("etc")});
    home->setExpanded(true);
    folders->setFixedHeight(70);
    grid->addWidget(folders, 12, 0, 1, 3);
    // A menu bar, as in Kate.
    auto *menuBar = new QMenuBar;
    QMenu *fileMenu = menuBar->addMenu(QStringLiteral("File"));
    fileMenu->addAction(QStringLiteral("Open"));
    QMenu *editMenu = menuBar->addMenu(QStringLiteral("Edit"));
    editMenu->addAction(QStringLiteral("Copy"));
    grid->setMenuBar(menuBar);
    window->resize(380, 860);
    window->show();
    QTest::qWaitForWindowExposed(window);

    away();
    shot(QStringLiteral("rest"));
    const QList<std::pair<QString, QWidget *>> controls = {
        {QStringLiteral("button"), cancel}, {QStringLiteral("default"), ok}, {QStringLiteral("combo"), combo},
        {QStringLiteral("field"), field}, {QStringLiteral("checkbox"), box}, {QStringLiteral("checked"), checked},
        {QStringLiteral("radio"), radio}, {QStringLiteral("slider"), slider}};
    for (const auto &[name, w] : controls) {
        const QPoint centre = w->rect().center();
        QTest::mouseMove(w, centre);
        shot(name + QStringLiteral("-hover"));
        if (name == QStringLiteral("field") || name == QStringLiteral("combo")) {
            continue; // a press would focus the field / open the list
        }
        QTest::mousePress(w, Qt::LeftButton, {}, centre);
        shot(name + QStringLiteral("-pressed"));
        // Let go off the control: nothing is toggled.
        QTest::mouseMove(w, QPoint(-50, -50));
        QTest::mouseRelease(w, Qt::LeftButton, {}, QPoint(-50, -50));
        away();
    }
    for (const auto &[name, w] : std::initializer_list<std::pair<QString, QWidget *>>{
             {QStringLiteral("toolbutton"), forward}, {QStringLiteral("splitbutton"), viewMode}}) {
        QTest::mouseMove(w, w->rect().center());
        shot(name + QStringLiteral("-hover"));
    }
    // A tool button held (let go off it), then the checked one hovered.
    QTest::mouseMove(viewMode, QPoint(6, viewMode->height() / 2));
    QTest::mousePress(viewMode, Qt::LeftButton, {}, QPoint(6, viewMode->height() / 2));
    shot(QStringLiteral("toolbutton-pressed"));
    QTest::mouseMove(viewMode, QPoint(-50, -50));
    QTest::mouseRelease(viewMode, Qt::LeftButton, {}, QPoint(-50, -50));
    QTest::mouseMove(preview, preview->rect().center());
    shot(QStringLiteral("toolbutton-checked-hover"));
    away();
    // The menu bar's "Edit" open (QMenuBar's own API: synthetic hover
    // doesn't reach it offscreen).
    menuBar->setActiveAction(editMenu->menuAction());
    shot(QStringLiteral("menubar-open"));
    editMenu->close();
    away();
    QToolTip::showText(window->mapToGlobal(QPoint(40, 40)), QStringLiteral("Size: 4 KiB"), window);
    QTest::qWait(300);
    if (QWidget *tip = QApplication::topLevelAt(window->mapToGlobal(QPoint(50, 50)))) {
        if (tip != window) tip->grab().save(QStringLiteral("tooltip.png"));
    }
    for (QWidget *w : QApplication::topLevelWidgets()) {
        if (w->inherits("QTipLabel") && w->isVisible()) w->grab().save(QStringLiteral("tooltip.png"));
    }
    QToolTip::hideText();
    // The Date column's header hovered; the spin box's up arrow hovered.
    QHeaderView *header = tree->header();
    QTest::mouseMove(header->viewport(), QPoint(header->sectionViewportPosition(1) + 20, header->height() / 2));
    shot(QStringLiteral("header-hover"));
    QTest::mouseMove(spin, QPoint(spin->width() - 6, spin->height() / 4));
    shot(QStringLiteral("spin-hover"));
    away();
    // The closed folder's arrow hovered.
    const QRect rootRect = folders->visualItemRect(root);
    QTest::mouseMove(folders->viewport(), QPoint(rootRect.left() - folders->indentation() / 2, rootRect.center().y()));
    shot(QStringLiteral("tree-arrow-hover"));
    QTest::mouseMove(folders->viewport(), QPoint(4, rootRect.center().y()));
    QTest::mouseMove(folders->viewport(), QPoint(folders->indentation() / 2, folders->visualItemRect(home).center().y()));
    shot(QStringLiteral("tree-open-arrow-hover"));
    away();
    // Keyboard focus (as after Tab): a check box, then a button.
    box->setFocus(Qt::TabFocusReason);
    shot(QStringLiteral("focus-checkbox"));
    cancel->setFocus(Qt::TabFocusReason);
    shot(QStringLiteral("focus-button"));
    window->setFocus();
    // The second tab, the list's second row and its scroll bar, hovered.
    const QRect second = tabs->tabBar()->tabRect(1);
    QTest::mouseMove(tabs->tabBar(), second.center());
    shot(QStringLiteral("tab-hover"));
    QTest::mouseMove(list->viewport(), list->visualItemRect(list->item(2)).center());
    shot(QStringLiteral("list-hover"));
    QScrollBar *bar = list->verticalScrollBar();
    QTest::mouseMove(bar, QPoint(bar->width() / 2, bar->width() + 10));
    shot(QStringLiteral("scroll-hover"));
    QTest::mouseMove(bar, QPoint(bar->width() / 2, bar->height() - bar->width() / 2));
    shot(QStringLiteral("scroll-arrow-hover"));
    // At the end: the down arrow can't scroll further (hovered, pressed).
    list->scrollToBottom();
    const QPoint down(bar->width() / 2, bar->height() - bar->width() / 2);
    QTest::mouseMove(bar, down);
    shot(QStringLiteral("scroll-end-hover"));
    QTest::mousePress(bar, Qt::LeftButton, {}, down);
    shot(QStringLiteral("scroll-end-pressed"));
    QTest::mouseRelease(bar, Qt::LeftButton, {}, down);
    away();
    shot(QStringLiteral("scroll-end"));
    // A menu with separators, a checked and a radio item and a submenu,
    // "Send to" hovered and its submenu open (through QMenu's own API:
    // synthetic pointer moves don't reach Wayland popups).
    // A context menu like Dolphin's: most actions with icons, some without.
    // Grabbed with menu icons shown, then hidden (System Settings' "Show
    // icons in menus" off sets Qt::AA_DontShowIconsInMenus).
    QMenu iconMenu;
    iconMenu.addAction(QIcon::fromTheme(QStringLiteral("document-open")), QStringLiteral("Open"));
    iconMenu.addAction(QStringLiteral("Open with..."));
    iconMenu.addSeparator();
    iconMenu.addAction(QIcon::fromTheme(QStringLiteral("edit-cut")), QStringLiteral("Cut"));
    iconMenu.addAction(QIcon::fromTheme(QStringLiteral("edit-copy")), QStringLiteral("Copy"));
    iconMenu.addAction(QIcon::fromTheme(QStringLiteral("edit-rename")), QStringLiteral("Rename"));
    iconMenu.addAction(QIcon::fromTheme(QStringLiteral("edit-delete")), QStringLiteral("Delete"));
    iconMenu.addSeparator();
    iconMenu.addAction(QIcon::fromTheme(QStringLiteral("document-properties")), QStringLiteral("Properties"));
    for (bool hidden : {false, true}) {
        QCoreApplication::setAttribute(Qt::AA_DontShowIconsInMenus, hidden);
        iconMenu.popup(window->mapToGlobal(QPoint(20, 20)));
        QTest::qWaitForWindowExposed(&iconMenu);
        QTest::qWait(100);
        iconMenu.grab().save(hidden ? QStringLiteral("menu-icons-hidden.png") : QStringLiteral("menu-icons.png"));
        iconMenu.close();
    }
    // The same with a checkable item (a check column).
    QAction *hiddenFiles = iconMenu.addAction(QStringLiteral("Show hidden files"));
    hiddenFiles->setCheckable(true);
    hiddenFiles->setChecked(true);
    for (bool hidden : {false, true}) {
        QCoreApplication::setAttribute(Qt::AA_DontShowIconsInMenus, hidden);
        iconMenu.popup(window->mapToGlobal(QPoint(20, 20)));
        QTest::qWaitForWindowExposed(&iconMenu);
        QTest::qWait(100);
        iconMenu.grab().save(hidden ? QStringLiteral("menu-check-icons-hidden.png") : QStringLiteral("menu-check-icons.png"));
        iconMenu.close();
    }
    QCoreApplication::setAttribute(Qt::AA_DontShowIconsInMenus, false);

    QMenu menu;
    menu.addAction(QStringLiteral("Open"));
    menu.addAction(QStringLiteral("Open in new window"));
    menu.addSeparator();
    menu.addAction(QStringLiteral("Copy"));
    menu.addAction(QStringLiteral("Paste"))->setEnabled(false);
    QMenu *sendTo = menu.addMenu(QStringLiteral("Send to"));
    sendTo->addAction(QStringLiteral("Desktop"));
    sendTo->addAction(QStringLiteral("Documents"));
    QAction *checkable = menu.addAction(QStringLiteral("Show hidden files"));
    checkable->setCheckable(true);
    checkable->setChecked(true);
    // KDE's actions mostly have icons (Dolphin's "Show Hidden Files" does).
    QAction *iconCheck = menu.addAction(QIcon::fromTheme(QStringLiteral("view-hidden")), QStringLiteral("Hidden (icon)"));
    iconCheck->setCheckable(true);
    iconCheck->setChecked(true);
    menu.addAction(QStringLiteral("Unchecked"))->setCheckable(true);
    auto *group = new QActionGroup(&menu);
    for (const QString &name : {QStringLiteral("Icons"), QStringLiteral("Details")}) {
        QAction *a = menu.addAction(name);
        a->setCheckable(true);
        a->setChecked(name == QStringLiteral("Details"));
        group->addAction(a);
    }
    menu.addSeparator();
    menu.addAction(QStringLiteral("Properties"));
    menu.popup(window->mapToGlobal(QPoint(20, 20)));
    QTest::qWaitForWindowExposed(&menu);
    menu.setActiveAction(sendTo->menuAction());
    QTest::qWait(150);
    menu.grab().save(QStringLiteral("menu.png"));
    QTest::keyClick(&menu, Qt::Key_Right);
    QTest::qWaitForWindowExposed(sendTo);
    QTest::qWait(150);
    sendTo->grab().save(QStringLiteral("submenu.png"));
    // KV_HOLD=seconds keeps both open, for a screenshot of the real screen.
    QTest::qWait(qEnvironmentVariableIntValue("KV_HOLD") * 1000);
    sendTo->close();
    menu.close();
    away();
    field->setFocus();
    shot(QStringLiteral("field-focus"));
    field->setText(QStringLiteral("Selected text"));
    field->selectAll();
    shot(QStringLiteral("field-selection"));
    // The list focused: its selected row as in a focused view, another hovered.
    list->scrollToTop();
    list->setFocus();
    QTest::mouseMove(list->viewport(), list->visualItemRect(list->item(3)).center());
    shot(QStringLiteral("list-focus"));
    return 0;
}
