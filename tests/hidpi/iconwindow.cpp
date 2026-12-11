// A Qt Widgets window for tests/hidpi: themed icons in tool buttons, a
// list and a tree, at several x offsets (so some land between device
// pixels at a fractional scale), plus a few framed controls.
#include <QApplication>
#include <QCheckBox>
#include <QComboBox>
#include <QGridLayout>
#include <QLineEdit>
#include <QListWidget>
#include <QPushButton>
#include <QToolButton>
#include <QTreeWidget>
#include <QWidget>

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    QWidget window;
    window.setWindowTitle(QStringLiteral("hidpi icons"));
    auto *grid = new QGridLayout(&window);
    const QStringList names = {"go-previous", "go-next", "go-up", "view-refresh", "edit-copy", "edit-paste",
                               "edit-delete", "folder", "document-new", "view-list-details", "view-list-icons",
                               "system-search", "configure", "media-playback-start", "list-add"};
    for (int row = 0; row < 3; ++row) {
        auto *line = new QWidget;
        auto *h = new QHBoxLayout(line);
        h->setContentsMargins(row, 0, 0, 0);  // 0, 1, 2 px offsets
        h->setSpacing(1 + row);
        for (const QString &n : names) {
            auto *b = new QToolButton;
            b->setIcon(QIcon::fromTheme(n));
            b->setAutoRaise(true);
            h->addWidget(b);
        }
        h->addStretch();
        grid->addWidget(line, row, 0, 1, 2);
    }
    auto *list = new QListWidget;
    for (const QString &n : {"folder", "folder-documents", "folder-download", "text-plain", "image-png", "user-trash"})
        new QListWidgetItem(QIcon::fromTheme(n), n, list);
    auto *tree = new QTreeWidget;
    tree->setHeaderLabel(QStringLiteral("Places"));
    auto *home = new QTreeWidgetItem(tree, {QStringLiteral("Home")});
    home->setIcon(0, QIcon::fromTheme("user-home"));
    for (const QString &n : {"Desktop", "Documents", "Downloads"}) {
        auto *i = new QTreeWidgetItem(home, {n});
        i->setIcon(0, QIcon::fromTheme("folder"));
    }
    tree->expandAll();
    grid->addWidget(list, 3, 0);
    grid->addWidget(tree, 3, 1);
    auto *combo = new QComboBox;
    combo->addItem(QIcon::fromTheme("folder"), QStringLiteral("Quick access"));
    grid->addWidget(combo, 4, 0);
    grid->addWidget(new QLineEdit(QStringLiteral("Search")), 4, 1);
    grid->addWidget(new QCheckBox(QStringLiteral("Hidden items")), 5, 0);
    auto *ok = new QPushButton(QIcon::fromTheme("dialog-ok"), QStringLiteral("OK"));
    grid->addWidget(ok, 5, 1);
    window.resize(620, 420);
    window.show();
    return app.exec();
}
