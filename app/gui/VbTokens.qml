pragma Singleton
import QtQuick 2.15
import StreamingPreferences 1.0
import InputMode 1.0

// Couchmis design tokens — TV redesign ("couch" direction).
// Reference: the "Couchmis — refonte UI TV" design canvas (1920x1080 TV frames).
//
// - Two themes (dark / light), chosen in Settings > Interface (StreamingPreferences.uiTheme).
// - Every size goes through px(): values are authored for a 1080p TV, then multiplied by the
//   viewport (so a 1280x800 Deck gets the same proportions) and by the user's interface size.
// - Focus is the inverse of the ground (no accent colour, no glow). Colour only means something:
//   live / danger / warning.
// - Titles and button hints use Barlow Condensed in caps; everything else Geist; figures Geist Mono.
//
// Registered as a QML singleton in app/main.cpp (qrc:/gui/VbTokens.qml, "Vibemis.Redesign").
// Legacy names from the previous dark-only token set are kept below and re-pointed at this
// palette, so screens that still use them follow the theme and the scale.
QtObject {
    id: t

    // ======================================================================
    //  Theme
    // ======================================================================
    readonly property bool light: StreamingPreferences.uiTheme === 1

    readonly property color ground:   light ? "#F2F1ED" : "#0F1113"   // screen background
    readonly property color surface:  light ? "#FFFFFF" : "#1A1D21"   // tiles, panels, rows
    readonly property color surface2: light ? "#E7E5E0" : "#24282D"   // chips, switch track, hover
    readonly property color line:     light ? Qt.rgba(0, 0, 0, 0.09) : Qt.rgba(1, 1, 1, 0.09)
    readonly property color ink:      light ? "#15171A" : "#F3F1EC"   // primary text
    readonly property color ink2:     light ? "#555A61" : "#A7ABB0"   // secondary text (AA on ground)
    readonly property color ink3:     light ? "#62676E" : "#878C92"   // tertiary / offline (AA on ground)
    readonly property color focusBg:  light ? "#15171A" : "#F3F1EC"   // focused element fill = inverse
    readonly property color focusInk: light ? "#F7F6F2" : "#0F1113"   // text on a focused element
    readonly property color live:     light ? "#17784A" : "#6FD49B"   // online, running, switch on
    readonly property color danger:   light ? "#B93A2B" : "#FF8F80"   // destructive
    readonly property color warning:  light ? "#8A5A05" : "#E0A030"   // advisory
    readonly property color info:     light ? "#3C6A96" : "#80A0C0"   // neutral note
    readonly property color scrim:    Qt.rgba(8 / 255, 9 / 255, 11 / 255, light ? 0.45 : 0.62)

    // ======================================================================
    //  Scale
    // ======================================================================
    readonly property var scaleSteps: [0.9, 1.0, 1.15, 1.3, 1.5]
    readonly property real userScale: scaleSteps[Math.max(0, Math.min(scaleSteps.length - 1,
                                                                      StreamingPreferences.uiScaleIndex))]
    // Set by main.qml from the window height. Authored sizes are for 1080 px.
    property real viewportHeight: 1080
    readonly property real viewportFactor: Math.max(0.6, Math.min(2.0, viewportHeight / 1080))
    readonly property real scale: userScale * viewportFactor
    function px(v) { return Math.round(v * scale) }

    // ======================================================================
    //  Type
    // ======================================================================
    readonly property string fontTitle: "Barlow Condensed"   // caps titles + hint labels
    readonly property string fontText:  "Geist"
    readonly property string fontMono:  "Geist Mono"

    readonly property int typeHero:   px(132)  // focused game title
    readonly property int typeScreen: px(72)   // screen titles (HOSTS, SETTINGS)
    readonly property int typeTile:   px(54)   // host names
    readonly property int typePoster: px(36)   // poster titles
    readonly property int typeHint:   px(30)   // button-hint labels
    readonly property int typeRow:    px(28)   // list rows, settings rows
    readonly property int typeMeta:   px(24)   // status lines, values
    readonly property int typeHelp:   px(22)   // help lines — nothing smaller
    // Tight caps: -0.01em, in px for font.letterSpacing.
    function tight(size) { return -0.01 * size }

    // ======================================================================
    //  Layout
    // ======================================================================
    readonly property int safeX:      px(112)  // TV title-safe side margin
    readonly property int safeTop:    px(72)
    readonly property int safeBottom: px(64)
    readonly property int gapTile:    px(40)
    readonly property int gapPoster:  px(32)
    readonly property int tileW:      px(440)
    readonly property int tileH:      px(320)
    readonly property int posterW:    px(240)
    readonly property int posterH:    px(360)
    readonly property int rowH:       px(96)
    readonly property int glyphSize:  px(56)   // hint glyphs
    readonly property int radiusTile:   px(28)
    readonly property int radiusPoster: px(20)
    readonly property int radiusRow:    px(22)

    // ---- Focus: inverse fill, ring with a gap, small lift ----
    readonly property int  focusRingWidth: Math.max(2, px(4))
    readonly property int  focusRingGap:   Math.max(2, px(6))
    readonly property real focusLift:      1.04

    // ======================================================================
    //  Motion (ms). Short, eased out, never blocking: a new press cancels and lands.
    // ======================================================================
    property bool reduceMotion: false
    readonly property int motionFocus:      reduceMotion ? 0 : 140   // highlight / ring move
    readonly property int motionPush:       reduceMotion ? 0 : 240   // screen push / pop
    readonly property int motionOverlayIn:  reduceMotion ? 0 : 260   // quick menu, sheets
    readonly property int motionOverlayOut: reduceMotion ? 0 : 180
    readonly property int motionFade:       reduceMotion ? 100 : 120 // glyph swap, cross-fades
    readonly property int motionPress:      reduceMotion ? 0 : 80
    readonly property int easeOut:      Easing.OutCubic
    readonly property int easeOutStrong: Easing.OutQuint
    readonly property int easeIn:       Easing.InCubic

    // ======================================================================
    //  Button glyphs
    // ======================================================================
    // "keyboard", "xbox", "playstation", "nintendo" or "generic".
    readonly property string glyphFamily: {
        switch (StreamingPreferences.uiGlyphFamily) {
        case 1: return "xbox"
        case 2: return "playstation"
        case 3: return "nintendo"
        case 4: return "generic"
        case 5: return "keyboard"
        default: return InputMode.keyboard ? "keyboard" : InputMode.gamepadFamily
        }
    }
    property bool showHints: StreamingPreferences.uiShowHints

    // ======================================================================
    //  Legacy names (previous dark-only token set), re-pointed at the palette above.
    // ======================================================================
    readonly property color bgApp:     ground
    readonly property color bgWindow:  ground
    readonly property color bgElev:    surface
    readonly property color bgElev2:   surface2
    readonly property color bgFooter:  ground
    readonly property color stroke:    line
    readonly property color strokeSoft: line
    readonly property color text:      ink
    readonly property color textDim:   ink2
    readonly property color textMute:  ink2

    // No brand accent on surfaces any more: "accent" is the focus colour (inverse of the ground).
    readonly property var accentOptions: ["#00CCCC", "#7C8CF8", "#3ED598", "#F0A868"]
    property int accentIndex: StreamingPreferences.uiAccentIndex
    readonly property color accent:       focusBg
    readonly property color accentHi:     focusBg
    readonly property color accentPressed: ink2
    readonly property color textOnAccent: focusInk

    readonly property color statusOnline:  live
    readonly property color statusOffline: ink3
    readonly property color statusDanger:  danger

    readonly property string fontDisplay: fontTitle
    readonly property string fontBody:    fontText
    readonly property int sizeScreenTitle:  typeScreen
    readonly property int sizeSectionTitle: px(44)
    readonly property int sizeCardName:     px(40)
    readonly property int sizeBody:         px(26)
    readonly property int sizeLabel:        typeMeta
    readonly property int sizeBadge:        typeHelp
    readonly property int sizeWordmark:     px(30)
    readonly property real wordmarkSpacing: 0
    readonly property real badgeSpacing:    0.6

    readonly property int radiusWindow:     px(20)
    readonly property int radiusCard:       radiusTile
    readonly property int radiusDialog:     px(28)
    readonly property int radiusControl:    px(16)
    readonly property int radiusIconButton: px(16)
    readonly property int radiusPill:       999
    readonly property int radiusBadge:      px(8)

    readonly property int screenPadX: safeX
    readonly property int screenPadY: safeTop
    readonly property int headerH:    px(96)
    readonly property int footerH:    px(96)
    readonly property int cardGap:    gapTile
    readonly property int tileGap:    gapPoster
    readonly property int iconButton: px(64)

    readonly property int minHitTarget: px(64)
    readonly property int listRowH:     rowH
    readonly property int buttonGlyphD: glyphSize

    readonly property int   focusBorder:    focusRingWidth
    readonly property int   focusGlow:      0
    readonly property real  focusGlowAlpha: 0
    readonly property color focusedFill:    surface2
    readonly property color focusGlowColor: "transparent"

    readonly property int onlinePulseMs: 2400
    readonly property int caretBlinkMs:  1000
    readonly property int sheetInMs:     motionOverlayIn
    readonly property color dialogScrim: scrim
    readonly property color sheetScrim:  scrim

    readonly property color surfaceSunken:  ground
    readonly property color surfaceBase:    ground
    readonly property color surfaceRaised:  surface
    readonly property color surfaceOverlay: surface2
    readonly property color surfaceFooter:  ground
    readonly property color divider:        line
    readonly property color dividerSoft:    line

    readonly property color textPrimary:   ink
    readonly property color textSecondary: ink2
    readonly property color textTertiary:  ink2
    readonly property color textDisabled:  ink3

    readonly property color interactiveHover:   surface2
    readonly property color interactiveFocus:   surface2
    readonly property color interactivePressed: surface
    readonly property color controlTrackOff:    surface2
    readonly property color controlTrackOn:     live
    readonly property real  disabledOpacity:    0.38

    readonly property color statusSuccess: live
    readonly property color statusWarning: warning
    readonly property color statusInfo:    info

    readonly property int space1: px(6)
    readonly property int space2: px(10)
    readonly property int space3: px(16)
    readonly property int space4: px(24)
    readonly property int space5: px(36)
    readonly property int space6: px(48)

    readonly property int typeDisplay: typeScreen
    readonly property int typeTitle:   px(44)
    readonly property int typeHeading: px(40)
    readonly property int typeBody:    sizeBody
    readonly property int typeLabel:   typeMeta
    readonly property int typeCaption: typeHelp
}
