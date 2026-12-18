#include "deckmetrics.h"
#include "deckprofiles.h"
#include "decksequence.h"
#include <QDateTime>
#include <QJsonDocument>
#include <QStandardPaths>
#include <QFile>
#include <QDir>
#include <Limelight.h>
#include <atomic>
#include <condition_variable>
#include <mutex>
#include <thread>

namespace {
Deck::Sequence video;
uint32_t lastFrame;
std::atomic<uint64_t> received{0}, missing{0}, reorders{0}, frames{0}, gaps{0};
std::atomic<bool> enabled{false};
std::thread sampler;
std::mutex guard;
std::condition_variable wake;
bool stopping = false;
bool switched = false;
QString directory() {
    return QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation)+"/sessions";
}
void sample(QFile& out, const QString& event) {
    auto row = Deck::wifiLink();
    uint32_t rtt, variance;
    if (LiGetEstimatedRttInfo(&rtt, &variance)) {
        row["rtt_ms"] = rtt;
        row["rtt_variance_ms"] = variance;
    }
    row["rtp_received"] = qlonglong(received.load());
    row["rtp_missing"] = qlonglong(missing.load());
    row["rtp_reordered"] = qlonglong(reorders.load());
    row["frames"] = qlonglong(frames.load());
    row["frame_gaps"] = qlonglong(gaps.load());
    row["event"] = event;
    row["utc"] = QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs);
    out.write(QJsonDocument::fromVariant(row).toJson(QJsonDocument::Compact)+'\n');
    out.flush();
}
}

extern "C" void deckObserveSequence(uint16_t seq) {
    if (!enabled.load(std::memory_order_relaxed)) return;
    video.observe(seq);
    received.store(video.received, std::memory_order_relaxed);
    missing.store(video.expected-video.received, std::memory_order_relaxed);
    reorders.store(video.reordered, std::memory_order_relaxed);
}
void Deck::frame(uint32_t number) {
    if (!enabled.load(std::memory_order_relaxed)) return;
    uint32_t delta = number - lastFrame;
    if (frames && (delta == 0 || delta > 0x7fffffffU)) return;
    if (frames) gaps += delta-1;
    lastFrame = number;
    ++frames;
}
void Deck::resetMetrics() {
    video = {};
    lastFrame = 0;
    frames = gaps = missing = received = reorders = 0;
    enabled = Config::read().logging;
}
void Deck::startMetrics(int width, int height, int fps, int kbps) {
    if (!enabled || sampler.joinable()) return;
    stopping = switched = false;
    sampler = std::thread([=]{
        QDir dir(directory());
        if (!dir.mkpath(".")) return;
        auto files = dir.entryList({"stream-*.jsonl"}, QDir::Files, QDir::Name);
        while (files.size() >= 20) dir.remove(files.takeFirst());
        QFile out(dir.filePath("stream-"+QDateTime::currentDateTimeUtc().toString("yyyyMMdd-HHmmss-zzz")+".jsonl"));
        if (!out.open(QIODevice::WriteOnly|QIODevice::NewOnly)) return;
        QVariantMap header{{"event","start"},{"width",width},{"height",height},{"fps",fps},{"kbps",kbps}};
        out.write(QJsonDocument::fromVariant(header).toJson(QJsonDocument::Compact)+'\n');
        std::unique_lock<std::mutex> lock(guard);
        while (!stopping) {
            lock.unlock();
            sample(out,"sample");
            lock.lock();
            wake.wait_for(lock,std::chrono::seconds(2),[]{return stopping;});
        }
        sample(out, switched ? "display_change" : "end");
    });
}
void Deck::stopMetrics(bool displayChanged) {
    enabled = false;
    if (!sampler.joinable()) return;
    {
        std::lock_guard<std::mutex> lock(guard);
        switched = displayChanged;
        stopping = true;
    }
    wake.notify_one();
    sampler.join();
}
QVariantMap Deck::networkSummary() {
    auto m = wifiLink();
    QDir dir(directory());
    auto files = dir.entryList({"stream-*.jsonl"},QDir::Files,QDir::Name);
    m["count"] = files.size();
    if (!files.isEmpty()) {
        QFile f(dir.filePath(files.last()));
        if (f.open(QIODevice::ReadOnly)) {
            f.seek(qMax<qint64>(0,f.size()-4096));
            auto last = f.readAll().trimmed().split('\n').last();
            m["last"] = QJsonDocument::fromJson(last).toVariant();
        }
    }
    return m;
}
