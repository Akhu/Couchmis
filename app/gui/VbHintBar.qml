import QtQuick 2.15
import QtQuick.Layouts 1.15
import Vibemis.Redesign 1.0

// Button hints, bottom right of every screen: glyph, then verb in condensed caps.
// No bar behind them. Three hints at most; the first one is the primary action (full ink),
// the others are secondary. Actions tied to one element belong next to it, not here.
//
// Feed `hints` (and optionally `hintsRight`, appended after them) as arrays of
//   { btn: "south", label: qsTr("Open"), action: function() { … } }
// `btn` is a position (south / east / west / north / lb / rb / lt / rt / menu / view / dpad…).
// The legacy { glyph: "Ⓐ" } form still works (Ⓐ Ⓑ Ⓧ Ⓨ ☰ LB RB).
// `action` is optional: when given, the hint is clickable with a mouse or a tap.
Item {
    id: bar
    property var hints: []
    property var hintsRight: []
    readonly property var allHints: (hints || []).concat(hintsRight || [])

    implicitHeight: VbTokens.footerH
    height: VbTokens.footerH
    visible: VbTokens.showHints

    function positionFor(hint) {
        if (hint.btn) return hint.btn
        switch (hint.glyph) {
        case "Ⓐ": case "A": return "south"
        case "Ⓑ": case "B": return "east"
        case "Ⓧ": case "X": return "west"
        case "Ⓨ": case "Y": return "north"
        case "☰": return "menu"
        case "LB": return "lb"
        case "RB": return "rb"
        case "LT": return "lt"
        case "RT": return "rt"
        default: return "south"
        }
    }

    RowLayout {
        anchors.right: parent.right
        anchors.rightMargin: VbTokens.safeX
        anchors.verticalCenter: parent.verticalCenter
        spacing: VbTokens.px(48)

        Repeater {
            model: bar.allHints
            delegate: Item {
                id: hintItem
                readonly property bool primary: index === 0
                implicitWidth: hintRow.implicitWidth
                implicitHeight: hintRow.implicitHeight
                Layout.alignment: Qt.AlignVCenter

                Row {
                    id: hintRow
                    spacing: VbTokens.px(16)
                    VbGlyph {
                        anchors.verticalCenter: parent.verticalCenter
                        btn: bar.positionFor(modelData)
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        font.family: VbTokens.fontTitle
                        font.weight: Font.DemiBold
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: VbTokens.typeHint * 0.01
                        font.pixelSize: VbTokens.typeHint
                        color: hintItem.primary ? VbTokens.ink : VbTokens.ink2
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -VbTokens.px(8)
                    enabled: typeof modelData.action === "function"
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: modelData.action()
                }
            }
        }
    }
}
