#include "deckprofiles.h"
#include <qt_windows.h>
#include <vector>

// Use active display paths so an external-only configuration still works.
// Qt and SDL share the native screen origins on per-monitor DPI-aware Windows.
std::optional<QPoint> Deck::tvOrigin()
{
    UINT32 pathCount = 0, modeCount = 0;
    if (GetDisplayConfigBufferSizes(QDC_ONLY_ACTIVE_PATHS, &pathCount, &modeCount) != ERROR_SUCCESS)
        return {};
    std::vector<DISPLAYCONFIG_PATH_INFO> paths(pathCount);
    std::vector<DISPLAYCONFIG_MODE_INFO> modes(modeCount);
    if (QueryDisplayConfig(QDC_ONLY_ACTIVE_PATHS, &pathCount, paths.data(),
                           &modeCount, modes.data(), nullptr) != ERROR_SUCCESS)
        return {};

    std::optional<QPoint> first;
    for (UINT32 i = 0; i < pathCount; ++i) {
        const auto& path = paths[i];
        switch (path.targetInfo.outputTechnology) {
        case DISPLAYCONFIG_OUTPUT_TECHNOLOGY_HDMI:
        case DISPLAYCONFIG_OUTPUT_TECHNOLOGY_DISPLAYPORT_EXTERNAL:
        case DISPLAYCONFIG_OUTPUT_TECHNOLOGY_DVI:
        case DISPLAYCONFIG_OUTPUT_TECHNOLOGY_INDIRECT_WIRED:
            break;
        default:
            continue;
        }
        auto index = path.sourceInfo.modeInfoIdx;
        if (index >= modeCount || modes[index].infoType != DISPLAYCONFIG_MODE_INFO_TYPE_SOURCE)
            continue;
        const auto& pos = modes[index].sourceMode.position;
        QPoint origin(pos.x, pos.y);
        if (origin.isNull())
            return origin;
        if (!first)
            first = origin;
    }
    return first;
}
