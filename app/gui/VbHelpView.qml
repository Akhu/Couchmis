import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import InputMode 1.0
import Vibemis.Redesign 1.0

// Help: a static reference sheet (nothing on it is actionable). Pushed onto the StackView by
// the Help button; B / Esc / Back pops it.
//
// TV look: no cards, sections separated by whitespace, condensed-caps section titles, Geist
// rows. Controller buttons are drawn with VbGlyph in the family of the last controller used
// (or the one picked in Settings > Interface); keyboard keys are drawn as keycaps. Everything
// goes through VbTokens, so the page follows the theme and the interface size.
//
// Cards may never be smaller than their content (BL-2153): on short windows the page scrolls
// (touch / drag, or Up / Down).
Item {
    id: helpView

    // Controller column: the active controller family, even when keyboard glyphs are showing.
    readonly property string padFamily: VbTokens.glyphFamily === "keyboard"
                                        ? (InputMode.gamepadFamily !== "" ? InputMode.gamepadFamily : "xbox")
                                        : VbTokens.glyphFamily
    readonly property int glyph: VbTokens.px(44)
    readonly property bool twoColumns: width - 2 * VbTokens.safeX >= VbTokens.px(1300)

    // ---- Pieces ----

    component SectionTitle: Text {
        Layout.fillWidth: true
        font.family: VbTokens.fontTitle
        font.weight: Font.Bold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: VbTokens.tight(VbTokens.typeHint)
        font.pixelSize: VbTokens.typeHint
        color: VbTokens.ink2
        wrapMode: Text.Wrap
        bottomPadding: VbTokens.px(8)
    }

    component RowLabel: Text {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        font.family: VbTokens.fontText
        font.weight: Font.Medium
        font.pixelSize: VbTokens.typeRow
        color: VbTokens.ink
        wrapMode: Text.Wrap
    }

    component HelpText: Text {
        Layout.fillWidth: true
        font.family: VbTokens.fontText
        font.pixelSize: VbTokens.typeHelp
        lineHeight: 1.3
        color: VbTokens.ink2
        wrapMode: Text.Wrap
    }

    // A keycap for any key (VbGlyph only knows the keys bound to button positions).
    // Same drawing as VbGlyph's keyboard family: outline plus a heavier bottom edge.
    component KeyCap: Item {
        id: cap
        property string label: ""
        property int size: VbTokens.px(44)
        readonly property int radius: Math.round(size * 0.2)
        implicitHeight: Math.round(size * 0.86)
        implicitWidth: Math.max(implicitHeight, capText.implicitWidth + Math.round(size * 0.4))
        Rectangle {
            anchors.fill: parent
            radius: cap.radius
            color: "transparent"
            border.width: Math.max(2, Math.round(cap.size * 0.06))
            border.color: VbTokens.ink
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Math.max(3, Math.round(cap.size * 0.12))
            color: VbTokens.ink
            bottomLeftRadius: cap.radius
            bottomRightRadius: cap.radius
        }
        Text {
            id: capText
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -Math.round(cap.size * 0.04)
            text: cap.label
            color: VbTokens.ink
            font.family: VbTokens.fontTitle
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            font.pixelSize: Math.round(cap.size * 0.46)
        }
    }

    // "+" between the parts of a chord.
    component Plus: Text {
        Layout.alignment: Qt.AlignVCenter
        text: "+"
        font.family: VbTokens.fontText
        font.pixelSize: VbTokens.typeMeta
        color: VbTokens.ink2
    }

    // A chord of controller buttons: positions joined by "+".
    component PadChord: RowLayout {
        id: chord
        property var buttons: []
        property string family: "xbox"
        property int size: VbTokens.px(44)
        spacing: VbTokens.px(10)
        Repeater {
            model: chord.buttons
            delegate: RowLayout {
                spacing: VbTokens.px(10)
                Layout.alignment: Qt.AlignVCenter
                Plus { visible: index > 0 }
                VbGlyph {
                    Layout.alignment: Qt.AlignVCenter
                    btn: modelData
                    family: chord.family
                    size: chord.size
                }
            }
        }
    }

    // ---- Page ----

    Rectangle { anchors.fill: parent; color: VbTokens.ground }

    // This screen has no actionable element, so focus would otherwise stay on the global
    // toolbar and B / Back would do nothing. Hold focus on the root Item (it draws nothing)
    // so B / Esc / Back pop the screen. Up / Down scroll when the page overflows.
    focus: true
    Component.onCompleted: helpView.forceActiveFocus()
    Keys.onEscapePressed: stackView.pop()
    Keys.onBackPressed: stackView.pop()
    Keys.onUpPressed: scrollBy(-VbTokens.px(120))
    Keys.onDownPressed: scrollBy(VbTokens.px(120))
    function scrollBy(delta) {
        var base = helpScroll.running ? helpScroll.to : helpFlick.contentY
        var to = Math.max(0, Math.min(Math.max(0, helpFlick.contentHeight - helpFlick.height), base + delta))
        helpScroll.stop()
        helpScroll.from = helpFlick.contentY
        helpScroll.to = to
        helpScroll.start()
    }
    NumberAnimation {
        id: helpScroll
        target: helpFlick
        property: "contentY"
        duration: VbTokens.motionFocus
        easing.type: VbTokens.easeOut
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Flickable {
            id: helpFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: helpGrid.implicitHeight + VbTokens.px(16) + VbTokens.px(48)
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            GridLayout {
                id: helpGrid
                x: VbTokens.safeX
                y: VbTokens.px(16)
                width: helpFlick.width - 2 * VbTokens.safeX
                columns: helpView.twoColumns ? 2 : 1
                columnSpacing: VbTokens.px(96)
                rowSpacing: VbTokens.px(64)

                // ---- Navigation: controller and keyboard side by side ----
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: VbTokens.px(18)

                    SectionTitle { text: qsTr("Navigation") }

                    // Rows: controller glyph | keycap | action.
                    Repeater {
                        model: [
                            { btn: "south", label: qsTr("Confirm") },
                            { btn: "east",  label: qsTr("Back") },
                            { btn: "west",  label: qsTr("Options") },
                            { btn: "north", label: qsTr("Secondary action") },
                            { btn: "menu",  label: qsTr("Settings") },
                            { btn: "lb",    label: qsTr("Previous category") },
                            { btn: "rb",    label: qsTr("Next category") }
                        ]
                        delegate: RowLayout {
                            Layout.fillWidth: true
                            spacing: VbTokens.px(28)
                            Item {
                                Layout.preferredWidth: helpView.glyph * 1.6
                                Layout.preferredHeight: helpView.glyph
                                VbGlyph {
                                    anchors.verticalCenter: parent.verticalCenter
                                    btn: modelData.btn
                                    family: helpView.padFamily
                                    size: helpView.glyph
                                }
                            }
                            Item {
                                Layout.preferredWidth: helpView.glyph * 2.2
                                Layout.preferredHeight: helpView.glyph
                                VbGlyph {
                                    anchors.verticalCenter: parent.verticalCenter
                                    btn: modelData.btn
                                    family: "keyboard"
                                    size: helpView.glyph
                                }
                            }
                            RowLabel { text: modelData.label }
                        }
                    }
                }

                // ---- Quick Menu ----
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: VbTokens.px(18)

                    SectionTitle { text: qsTr("Quick Menu") }
                    RowLabel { text: qsTr("Open the in-stream overlay") }
                    HelpText {
                        text: qsTr("Clipboard sync, server commands, and stream controls — any time during a session.")
                    }
                    PadChord {
                        Layout.topMargin: VbTokens.px(6)
                        family: helpView.padFamily
                        size: helpView.glyph
                        buttons: ["view", "lb", "rb", "north"]
                    }
                    RowLayout {
                        spacing: VbTokens.px(10)
                        KeyCap { label: "Ctrl"; size: helpView.glyph }
                        Plus {}
                        KeyCap { label: "Alt"; size: helpView.glyph }
                        Plus {}
                        KeyCap { label: "Shift"; size: helpView.glyph }
                        Plus {}
                        KeyCap { label: "\\"; size: helpView.glyph }
                    }
                }

                // ---- While streaming: keyboard ----
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: VbTokens.px(18)

                    SectionTitle { text: qsTr("While streaming · keyboard") }
                    RowLayout {
                        spacing: VbTokens.px(10)
                        HelpText {
                            Layout.fillWidth: false
                            text: qsTr("Hold")
                        }
                        KeyCap { label: "Ctrl"; size: helpView.glyph }
                        Plus {}
                        KeyCap { label: "Alt"; size: helpView.glyph }
                        Plus {}
                        KeyCap { label: "Shift"; size: helpView.glyph }
                        HelpText {
                            Layout.fillWidth: false
                            text: qsTr("then:")
                        }
                    }
                    Repeater {
                        model: [
                            { k: "\\", v: qsTr("Toggle Quick Menu") },
                            { k: "Q", v: qsTr("Quit stream") },
                            { k: "X", v: qsTr("Toggle fullscreen") },
                            { k: "S", v: qsTr("Performance stats") },
                            { k: "V", v: qsTr("Paste clipboard") }
                        ]
                        delegate: RowLayout {
                            Layout.fillWidth: true
                            spacing: VbTokens.px(28)
                            Item {
                                Layout.preferredWidth: helpView.glyph * 1.6
                                Layout.preferredHeight: helpView.glyph
                                KeyCap {
                                    anchors.verticalCenter: parent.verticalCenter
                                    label: modelData.k
                                    size: helpView.glyph
                                }
                            }
                            RowLabel { text: modelData.v }
                        }
                    }
                }

                // ---- While streaming: controller ----
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: VbTokens.px(18)

                    SectionTitle { text: qsTr("While streaming · controller") }
                    Repeater {
                        model: [
                            { buttons: ["menu", "view", "lb", "rb"], hold: false, v: qsTr("Quit stream") },
                            { buttons: ["view", "lb", "rb", "west"], hold: false, v: qsTr("Performance stats") },
                            { buttons: ["menu"], hold: true, v: qsTr("Mouse emulation") }
                        ]
                        delegate: ColumnLayout {
                            Layout.fillWidth: true
                            spacing: VbTokens.px(8)
                            RowLabel { text: modelData.v }
                            RowLayout {
                                spacing: VbTokens.px(10)
                                HelpText {
                                    visible: modelData.hold
                                    Layout.fillWidth: false
                                    text: qsTr("Hold")
                                }
                                PadChord {
                                    family: helpView.padFamily
                                    size: helpView.glyph
                                    buttons: modelData.buttons
                                }
                            }
                        }
                    }
                }

                // ---- Remote play ----
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    Layout.columnSpan: helpView.twoColumns ? 2 : 1
                    spacing: VbTokens.px(18)

                    SectionTitle { text: qsTr("Remote play") }
                    HelpText {
                        Layout.maximumWidth: VbTokens.px(1100)
                        textFormat: Text.StyledText
                        text: qsTr("Streaming over LAN works out of the box. For a different network, put both devices on <font color='%1'><b>Tailscale</b></font> and add the host by its Tailscale address — no port forwarding.")
                              .arg(VbTokens.ink)
                    }
                }
            }
        }

        // ---- Button hints (Back is the only action on the page) ----
        VbHintBar {
            Layout.fillWidth: true
            hints: [ { btn: "east", label: qsTr("Back"), action: function() { stackView.pop() } } ]
            hintsRight: [ { btn: "menu", label: qsTr("Settings") } ]
        }
    }
}
