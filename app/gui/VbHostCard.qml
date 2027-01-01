import QtQuick 2.15
import QtQuick.Shapes 1.15
import Vibemis.Redesign 1.0

// Host tile (Hosts screen). Pure visual: PcView's delegate binds model roles to these properties
// and owns input and activation.
//
// Surface tile, device icon top left, name in condensed caps and one status line at the bottom.
// Status: "Ready" (live dot), "Asleep" (grey dot, whole tile muted), "Checking" (grey dot, pulsing).
// Focus is the inverse of the ground (fill focusBg, text focusInk) with a ring drawn outside a gap,
// and a small lift. The status dot keeps its colour when focused.
//
// The host type, transport, latency and access summary are not drawn on the tile any more; they stay
// in the host options sheet and the details dialog. Their properties are kept so callers still bind.
Item {
    id: card

    property string hostName: ""
    property bool online: false
    property bool paired: false
    property bool statusUnknown: false
    property bool busy: false                // a game is running on the host
    property string runningGame: ""          // its name, when the model knows it
    property bool focused: false

    // Kept for callers; not drawn on the tile.
    property string accessText: ""
    property string hostBadge: ""
    property bool badgeAccent: false
    property string metaText: ""

    readonly property bool asleep: !online && !statusUnknown
    readonly property color inkColor: focused ? VbTokens.focusInk : (asleep ? VbTokens.ink2 : VbTokens.ink)
    readonly property color metaColor: focused ? VbTokens.focusInk : VbTokens.ink2
    readonly property string statusText: {
        if (statusUnknown) return qsTr("Checking")
        if (!online) return qsTr("Asleep")
        if (runningGame !== "") return qsTr("Playing %1").arg(runningGame)
        if (busy) return qsTr("In game")
        if (!paired) return qsTr("Not paired")
        return qsTr("Ready")
    }

    implicitWidth: VbTokens.tileW
    implicitHeight: VbTokens.tileH

    scale: focused ? VbTokens.focusLift : 1.0
    Behavior on scale { NumberAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }

    // Focus ring: focusRingWidth wide, focusRingGap outside the tile, in the focus colour.
    Rectangle {
        readonly property int out: VbTokens.focusRingGap + VbTokens.focusRingWidth
        anchors.fill: parent
        anchors.margins: -out
        radius: VbTokens.radiusTile + out
        color: "transparent"
        border.width: VbTokens.focusRingWidth
        border.color: VbTokens.focusBg
        antialiasing: true
        opacity: card.focused ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
    }

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: VbTokens.radiusTile
        color: card.focused ? VbTokens.focusBg : VbTokens.surface
        antialiasing: true
        Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
    }

    Item {
        id: content
        anchors.fill: parent
        anchors.margins: VbTokens.px(40)

        // Device icon: a monitor outline (48-unit artwork, 2.6 stroke ≈ px(3) at px(56)).
        Item {
            id: icon
            readonly property int size: VbTokens.px(56)
            width: size
            height: size
            Shape {
                width: 48
                height: 48
                scale: icon.size / 48
                transformOrigin: Item.TopLeft
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: card.inkColor
                    strokeWidth: 2.6
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg { path: "M8 8h32a3 3 0 0 1 3 3v19a3 3 0 0 1 -3 3h-32a3 3 0 0 1 -3 -3v-19a3 3 0 0 1 3 -3z M18 40h12 M24 33v7" }
                }
            }
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: VbTokens.px(10)

            Text {
                width: parent.width
                text: card.hostName
                color: card.inkColor
                font.family: VbTokens.fontTitle
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                font.pixelSize: VbTokens.typeTile
                font.letterSpacing: VbTokens.tight(VbTokens.typeTile)
                lineHeight: 0.92
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
            }

            Row {
                width: parent.width
                spacing: VbTokens.px(12)

                Rectangle {
                    id: dot
                    anchors.verticalCenter: parent.verticalCenter
                    width: VbTokens.px(12)
                    height: width
                    radius: width / 2
                    color: card.online ? VbTokens.live : VbTokens.ink3
                    // Gentle pulse while the first status poll is pending.
                    property real pulse: 1
                    opacity: card.statusUnknown ? pulse : 1
                    SequentialAnimation on pulse {
                        running: card.statusUnknown && !VbTokens.reduceMotion
                        loops: Animation.Infinite
                        NumberAnimation { from: 1; to: 0.35; duration: VbTokens.onlinePulseMs / 2; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.35; to: 1; duration: VbTokens.onlinePulseMs / 2; easing.type: Easing.InOutSine }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - dot.width - parent.spacing
                    text: card.statusText
                    color: card.metaColor
                    opacity: card.focused ? 0.72 : 1
                    font.family: VbTokens.fontText
                    font.pixelSize: VbTokens.typeMeta
                    elide: Text.ElideRight
                    Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
                }
            }
        }
    }
}
