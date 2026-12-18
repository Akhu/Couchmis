#include "deckprofiles.h"
#include "decksequence.h"
#include "deckmetrics.h"
#include <QCoreApplication>
#include <QTemporaryDir>
#include <QStandardPaths>
#include <cassert>
#include <cstdio>

extern "C" bool LiGetEstimatedRttInfo(uint32_t* r, uint32_t* v) {
    *r = 12; *v = 2; return true;
}
extern "C" void deckObserveSequence(uint16_t);

int main(int argc, char** argv) {
    QTemporaryDir tmp;
    assert(tmp.isValid());
    qputenv("XDG_DATA_HOME", tmp.path().toUtf8());
    qputenv("XDG_CONFIG_HOME", tmp.path().toUtf8());
    QCoreApplication app(argc, argv);
    app.setOrganizationName("Test");
#ifdef Q_OS_MACOS
    // Native preferences and Application Support ignore XDG paths.
    QSettings::setDefaultFormat(QSettings::IniFormat);
    QSettings::setPath(QSettings::IniFormat, QSettings::UserScope, tmp.path());
    QStandardPaths::setTestModeEnabled(true);
    app.setApplicationName(QDir(tmp.path()).dirName());
#endif
    using namespace Deck;
    auto c = Config::read();
#if defined(Q_OS_MACOS) || defined(Q_OS_WIN)
    assert(c.select(false).size() == QSize(1920,1080) && c.select(false).fps() == 60);
#else
    assert(c.select(false).size() == QSize(1280,800) && c.select(false).fps() == 90);
#endif
    assert(c.mode == Automatic && !c.useTV(false) && c.useTV(true));
    assert(Config::write("mode",TV) && Config::read().useTV(false));
    assert(Config::write("mode",Standard) && !Config::read().useTV(true));
    assert(c.select(true).size() == QSize(3840,2160) && c.select(true).fps() == 60);
    assert(!Config::write("tvSize",7) && Config::write("mode",Portable));
    assert(!Config::read().useTV(true));
    assert(QDir(tmp.path()).mkdir("card1-HDMI-A-1"));
    auto set = [&](QString key, QByteArray value) {
        QFile f(tmp.filePath("card1-HDMI-A-1/"+key));
        assert(f.open(QIODevice::WriteOnly) && f.write(value)==value.size());
    };
    set("status","connected\n");
    set("enabled","disabled");
    assert(!external(tmp.path()));
    set("enabled","enabled");
    assert(external(tmp.path()));
    DisplayWatch w;
    assert(!w.switchDue(true,10) && !w.switchDue(false,1000));
    assert(!w.switchDue(true,3100) && !w.switchDue(true,6099) && w.switchDue(true,6100));
    resetMetrics();
    startMetrics(1280,800,90,25000);
    for (auto n : {65534,0,65535,0,2}) deckObserveSequence(n);
    frame(41); frame(43);
    stopMetrics(true);
    auto summary = networkSummary();
    auto last = summary["last"].toMap();
    assert(last["rtp_received"]==4 && last["rtp_missing"]==1 && last["rtp_reordered"]==1);
    assert(last["frame_gaps"]==1 && last["rtt_ms"]==12 && last["event"]=="display_change");
    assert(Config::write("logging",0));
    resetMetrics(); startMetrics(1280,800,90,25000); stopMetrics(false);
    assert(networkSummary()["count"]==1);
#ifdef Q_OS_MACOS
    QDir(QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation)).removeRecursively();
#endif
    printf("PASS. Wi-Fi channel available: %s\n",summary.contains("channel")?"yes":"no");
}
