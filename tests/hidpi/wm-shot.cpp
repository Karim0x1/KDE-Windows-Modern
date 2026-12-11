// Saves the nested KWin's screen at device resolution: wm-shot FILE.png
// (KWin's ScreenShot2; the session's .desktop file authorises this binary).
#include <QCoreApplication>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDBusUnixFileDescriptor>
#include <QImage>
#include <unistd.h>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    if (argc < 2) return 2;
    QDBusInterface shot("org.kde.KWin", "/org/kde/KWin/ScreenShot2", "org.kde.KWin.ScreenShot2");
    int p[2];
    if (pipe(p) != 0) return 1;
    QDBusReply<QVariantMap> r = shot.call("CaptureActiveScreen", QVariantMap{{"native-resolution", true}},
                                          QVariant::fromValue(QDBusUnixFileDescriptor(p[1])));
    ::close(p[1]);
    if (!r.isValid()) { qWarning() << r.error().message(); return 1; }
    QByteArray data; char buf[1 << 16]; ssize_t n;
    while ((n = ::read(p[0], buf, sizeof buf)) > 0) data.append(buf, n);
    ::close(p[0]);
    const auto m = r.value();
    QImage im(reinterpret_cast<const uchar *>(data.constData()), m["width"].toUInt(), m["height"].toUInt(),
              m["stride"].toUInt(), static_cast<QImage::Format>(m["format"].toUInt()));
    return im.copy().save(QString::fromLocal8Bit(argv[1])) ? 0 : 1;
}
