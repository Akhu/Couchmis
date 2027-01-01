pragma Singleton
import QtQuick 2.9
import Vibemis.Redesign 1.0

// Vibemis design tokens (legacy alias). Import as `import Theme 1.0` and reference e.g.
// Theme.accent, Theme.spacingM, Theme.fontSection. Registered as a QML singleton in
// app/main.cpp via qmlRegisterSingletonType(QUrl("qrc:/gui/Theme.qml"), "Theme", 1, 0, "Theme").
// BL-2077: the accent is no longer a hardcoded literal here — it resolves through the
// VbTokens design-token system so there is ONE source of truth for the brand accent
// (default #00CCCC) and it follows the user's accent selection.
QtObject {
    // ---- Color ----
    readonly property color accent:        VbTokens.accent  // BL-2077: single source of truth (VbTokens brand accent, default #00CCCC)
    readonly property color accentPressed: VbTokens.accentPressed
    readonly property color background:    VbTokens.ground  // app root
    readonly property color surface:       VbTokens.surface  // raised surfaces / overlays
    readonly property color surfaceAlt:    VbTokens.surface2  // popups / combo dropdowns
    readonly property color border:        VbTokens.line
    readonly property color textPrimary:   VbTokens.ink
    readonly property color textSecondary: VbTokens.ink2
    readonly property color textTertiary:  VbTokens.ink2
    readonly property color textDisabled:  VbTokens.ink3
    readonly property color success:       VbTokens.live
    readonly property color warning:       VbTokens.warning  // the single amber
    readonly property color error:         VbTokens.danger
    readonly property color info:          VbTokens.info
    readonly property color scrim:         VbTokens.scrim

    // ---- Typography (pointSize; pair with bold where noted in DESIGN_SYSTEM.md) ----
    readonly property int fontDisplay: 24  // overlay/Quick Menu title (bold)
    readonly property int fontTitle:   20  // screen/toolbar titles (bold)
    readonly property int fontHeading: 14  // card titles, menu primary (bold)
    readonly property int fontSection: 12  // GroupBox section titles (bold)
    readonly property int fontBody:    11  // standard labels/body
    readonly property int fontCaption:  9  // hints, descriptions, advisories

    // ---- Spacing (4px base) ----
    readonly property int spacingXS:  4
    readonly property int spacingS:   8
    readonly property int spacingM:  12
    readonly property int spacingL:  16
    readonly property int spacingXL: 24

    // ---- Shape ----
    readonly property int radius:      10  // cards / overlays / toasts
    readonly property int radiusS:      5  // buttons / chips
    readonly property int borderWidth:  1

    // ---- Ergonomics (handheld touch/focus targets) ----
    readonly property int touchMinHeight: 40
    readonly property int touchMinWidth:  88
}
