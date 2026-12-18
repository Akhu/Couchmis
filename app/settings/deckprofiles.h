#pragma once

#include <QDir>
#include <QFile>
#include <QSettings>
#include <QSize>
#include <QVariantMap>
#include <array>
#ifdef Q_OS_MACOS
#include <CoreGraphics/CoreGraphics.h>
#endif
#if defined(Q_OS_MACOS) || defined(Q_OS_WIN)
#include <QPoint>
#include <optional>
#endif

namespace Deck {
enum Mode { Automatic, Portable, TV, Standard };
inline const std::array<QSize,7> sizes = {
    QSize(1280,720), QSize(1280,800), QSize(1920,1080), QSize(1920,1200),
    QSize(2560,1440), QSize(2560,1600), QSize(3840,2160)
};
inline const std::array<int,7> rates = {30, 40, 45, 60, 90, 120, 144};

inline bool external(const QString& path)
{
    const QDir drm(path);
    for (const QString& name : drm.entryList({"card*-DP-*", "card*-HDMI-*", "card*-DVI-*"}, QDir::Dirs)) {
        QFile status(drm.filePath(name + "/status"));
        QFile enabled(drm.filePath(name + "/enabled"));
        if (status.open(QIODevice::ReadOnly) && status.readLine().trimmed() == "connected" &&
            (!enabled.exists() || (enabled.open(QIODevice::ReadOnly) && enabled.readLine().trimmed() == "enabled")))
            return true;
    }
    return false;
}

#ifdef Q_OS_MACOS
// CoreGraphics, Qt and SDL use the same top-left desktop coordinates on macOS.
// Prefer the main display when external, including a Mac with its lid closed.
inline std::optional<QPoint> tvOrigin()
{
    CGDirectDisplayID displays[32];
    uint32_t count = 0;
    if (CGGetOnlineDisplayList(32, displays, &count) != kCGErrorSuccess)
        return {};
    std::optional<QPoint> first;
    for (uint32_t i = 0; i < count; ++i) {
        auto id = displays[i];
        if (CGDisplayIsBuiltin(id) || CGDisplayIsAsleep(id))
            continue;
        auto mirror = CGDisplayMirrorsDisplay(id);
        if (mirror != kCGNullDirectDisplay)
            id = mirror;
        if (!CGDisplayIsActive(id))
            continue;
        auto origin = CGDisplayBounds(id).origin;
        QPoint point(qRound(origin.x), qRound(origin.y));
        if (CGDisplayIsMain(id))
            return point;
        if (!first)
            first = point;
    }
    return first;
}
#elif defined(Q_OS_WIN)
std::optional<QPoint> tvOrigin();
#endif

inline bool external()
{
#if defined(Q_OS_MACOS) || defined(Q_OS_WIN)
    return tvOrigin().has_value();
#else
    return external(QStringLiteral("/sys/class/drm"));
#endif
}

struct Profile {
    int resolution, rate, mbps;
    QSize size() const { return sizes.at(resolution); }
    int fps() const { return rates.at(rate); }
};

struct Config {
    int mode = Automatic;
    bool reconnect = true;
    bool logging = true;
#if defined(Q_OS_MACOS) || defined(Q_OS_WIN)
    static constexpr Profile localDefault{2,3,25}; // 1080p60
#else
    static constexpr Profile localDefault{1,4,25};
#endif
    Profile handheld = localDefault, tv{6,3,80};

    bool useTV(bool connected) const { return mode == TV || (mode == Automatic && connected); }
    Profile select(bool connected) const { return useTV(connected) ? tv : handheld; }

    struct Field { const char* key; int min, max; };
    static inline constexpr Field fields[] = {
        {"mode",0,3},{"reconnect",0,1},{"logging",0,1},
        {"portableSize",0,6},{"portableRate",0,6},{"portableMbps",5,150},
        {"tvSize",0,6},{"tvRate",0,6},{"tvMbps",5,150}
    };
    static bool write(const QString& key, int value) {
        for (auto f : fields) {
            if (key == f.key && value >= f.min && value <= f.max) {
                QSettings s;
                s.setValue("Deck/" + key, value);
                s.sync();
                return s.status() == QSettings::NoError;
            }
        }
        return false;
    }
    static Config read() {
        QSettings s;
        auto get = [&](int i, int fallback){
            auto f = fields[i];
            bool ok = false;
            int value = s.value(QStringLiteral("Deck/") + f.key, fallback).toInt(&ok);
            return ok && value >= f.min && value <= f.max ? value : fallback;
        };
        return {get(0,0), get(1,1)!=0, get(2,1)!=0,
                {get(3,localDefault.resolution),get(4,localDefault.rate),get(5,localDefault.mbps)}, {get(6,6),get(7,3),get(8,80)}};
    }
    QVariantMap ui(bool connected) const {
        QVariantList resolutions, fps;
        for (auto size : sizes) resolutions << QString("%1 × %2").arg(size.width()).arg(size.height());
        for (int rate : rates) fps << rate;
        return {{"mode",mode},{"reconnect",int(reconnect)},{"logging",int(logging)},
                {"portableSize",handheld.resolution},{"portableRate",handheld.rate},{"portableMbps",handheld.mbps},
                {"tvSize",tv.resolution},{"tvRate",tv.rate},{"tvMbps",tv.mbps},
                {"external",connected},{"useTV",useTV(connected)},{"sizes",resolutions},{"rates",fps}};
    }
};

// Ignore transient link drops during HDMI mode changes. Time is monotonic.
struct DisplayWatch {
    bool initial = false;
    qint64 changed = -1;
    qint64 next = 0;
    bool switchDue(bool connected, qint64 now) {
        next = now + 750;
        if (connected == initial) changed = -1;
        else if (changed < 0) changed = now;
        return changed >= 0 && now - changed >= 3000;
    }
};
}
