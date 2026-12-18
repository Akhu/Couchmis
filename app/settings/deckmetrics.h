#pragma once
#include <QVariantMap>
#include <cstdint>
namespace Deck {
QVariantMap networkSummary();
QVariantMap wifiLink();
void resetMetrics();
void startMetrics(int width, int height, int fps, int kbps);
void stopMetrics(bool displayChanged);
void frame(uint32_t number);
}
