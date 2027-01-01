import QtQuick
import QtQuick.Shapes
import StreamingPreferences 1.0
import Vibemis.Redesign 1.0

// One button glyph, drawn (no font icons): the controller or key that triggers an action.
//
// `btn` names the action's POSITION, not a letter: south / east / west / north (face buttons),
// lb / rb / lt / rt, menu / view, dpad / dpad-v / dpad-h. The family (Xbox, PlayStation,
// Nintendo, neutral, keyboard) follows the last input device unless the user picked one in
// Settings, so the same hint reads "A", "✕", "B", a position dot, or "ENTER".
//
// Face buttons are solid discs, shoulders / triggers / menu keys are outlined, keys are keycaps.
// Monochrome: ink on the ground, or focus-ink when `inverted` (sitting on a focused element).
Item {
    id: g

    property string btn: "south"
    property string family: VbTokens.glyphFamily
    property int size: VbTokens.glyphSize
    property bool inverted: false

    readonly property color fill: inverted ? VbTokens.focusInk : VbTokens.ink
    readonly property color cut: inverted ? VbTokens.focusBg : VbTokens.ground

    readonly property bool kb: family === "keyboard"
    // "Swap A/B and X/Y" moves each action to the opposite face button: show the button that fires it.
    readonly property string pos: {
        if (kb || !StreamingPreferences.swapFaceButtons) return btn
        switch (btn) {
        case "south": return "east"
        case "east": return "south"
        case "west": return "north"
        case "north": return "west"
        default: return btn
        }
    }
    readonly property int faceIndex: ["south", "east", "west", "north"].indexOf(pos)
    readonly property bool isFace: !kb && faceIndex >= 0
    readonly property bool isCap: !kb && ["lb", "rb", "lt", "rt"].indexOf(btn) >= 0
    readonly property bool isTrigger: btn === "lt" || btn === "rt"
    readonly property bool isMenu: !kb && (btn === "menu" || btn === "view")
    readonly property bool isDpad: !kb && btn.indexOf("dpad") === 0

    readonly property string faceLetter: {
        if (family === "nintendo") return ["B", "A", "Y", "X"][faceIndex] || ""
        return ["A", "B", "X", "Y"][faceIndex] || ""
    }
    readonly property string capLabel: {
        var caps = {
            "xbox": { lb: "LB", rb: "RB", lt: "LT", rt: "RT" },
            "playstation": { lb: "L1", rb: "R1", lt: "L2", rt: "R2" },
            "nintendo": { lb: "L", rb: "R", lt: "ZL", rt: "ZR" },
            "generic": { lb: "L1", rb: "R1", lt: "L2", rt: "R2" }
        }
        var set = caps[family] || caps["xbox"]
        return set[btn] || ""
    }
    // Keys that fire each action (see InputMode for X / Y / S / Q / E).
    readonly property var keyLabels: {
        var map = {
            "south": ["Enter"], "east": ["Esc"], "west": ["X"], "north": ["Y"],
            "lb": ["Q"], "rb": ["E"], "lt": ["PgUp"], "rt": ["PgDn"],
            "menu": ["S"], "view": ["Tab"],
            "dpad": ["←", "↑", "↓", "→"], "dpad-v": ["↑", "↓"], "dpad-h": ["←", "→"]
        }
        return map[btn] || ["?"]
    }

    readonly property real stroke: Math.max(2, Math.round(size * 0.06))
    readonly property real icon: Math.round(size * 0.5)

    implicitHeight: size
    implicitWidth: kb ? keyRow.implicitWidth
                 : isCap ? capBox.width
                 : size

    // Short cross-fade when the glyph set changes (controller <-> keyboard).
    onFamilyChanged: swapFade.restart()
    NumberAnimation {
        id: swapFade
        target: g; property: "opacity"
        from: 0.15; to: 1
        duration: VbTokens.motionFade
        easing.type: Easing.Linear
    }

    // ---- Face button: solid disc ----
    Rectangle {
        visible: g.isFace
        anchors.centerIn: parent
        width: g.size; height: g.size; radius: g.size / 2
        color: g.fill

        Text {
            visible: g.family === "xbox" || g.family === "nintendo"
            anchors.centerIn: parent
            text: g.faceLetter
            color: g.cut
            font.family: VbTokens.fontText
            font.weight: Font.Bold
            font.pixelSize: Math.round(g.size * 0.52)
        }

        // PlayStation symbols, stroked in the cut colour.
        Shape {
            visible: g.family === "playstation"
            anchors.centerIn: parent
            width: g.icon; height: g.icon
            preferredRendererType: Shape.CurveRenderer
            ShapePath {   // cross (south)
                strokeColor: g.faceIndex === 0 ? g.cut : "transparent"; strokeWidth: g.icon * 0.14; fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: g.icon * 0.2; startY: g.icon * 0.2
                PathLine { x: g.icon * 0.8; y: g.icon * 0.8 }
                PathMove { x: g.icon * 0.8; y: g.icon * 0.2 }
                PathLine { x: g.icon * 0.2; y: g.icon * 0.8 }
            }
            ShapePath {   // circle (east)
                strokeColor: g.faceIndex === 1 ? g.cut : "transparent"; strokeWidth: g.icon * 0.14; fillColor: "transparent"
                PathAngleArc { centerX: g.icon / 2; centerY: g.icon / 2; radiusX: g.icon * 0.33; radiusY: g.icon * 0.33; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {   // square (west)
                strokeColor: g.faceIndex === 2 ? g.cut : "transparent"; strokeWidth: g.icon * 0.14; fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin
                startX: g.icon * 0.21; startY: g.icon * 0.21
                PathLine { x: g.icon * 0.79; y: g.icon * 0.21 }
                PathLine { x: g.icon * 0.79; y: g.icon * 0.79 }
                PathLine { x: g.icon * 0.21; y: g.icon * 0.79 }
                PathLine { x: g.icon * 0.21; y: g.icon * 0.21 }
            }
            ShapePath {   // triangle (north)
                strokeColor: g.faceIndex === 3 ? g.cut : "transparent"; strokeWidth: g.icon * 0.14; fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin
                startX: g.icon * 0.5; startY: g.icon * 0.19
                PathLine { x: g.icon * 0.83; y: g.icon * 0.77 }
                PathLine { x: g.icon * 0.17; y: g.icon * 0.77 }
                PathLine { x: g.icon * 0.5; y: g.icon * 0.19 }
            }
        }

        // Neutral: four dots in a diamond, the action's position filled.
        Item {
            visible: g.family === "generic"
            anchors.centerIn: parent
            width: g.icon; height: g.icon
            Repeater {
                model: [[0.5, 0.19, 3], [0.81, 0.5, 1], [0.5, 0.81, 0], [0.19, 0.5, 2]]
                Rectangle {
                    width: g.icon * 0.28; height: width; radius: width / 2
                    x: modelData[0] * g.icon - width / 2
                    y: modelData[1] * g.icon - height / 2
                    color: g.cut
                    opacity: modelData[2] === g.faceIndex ? 1 : 0.28
                }
            }
        }
    }

    // ---- Shoulders and triggers: outlined caps (triggers rounded on top) ----
    Rectangle {
        id: capBox
        visible: g.isCap
        anchors.verticalCenter: parent.verticalCenter
        height: Math.round(g.size * 0.8)
        width: Math.max(Math.round(g.size * 1.15), capText.implicitWidth + Math.round(g.size * 0.44))
        color: "transparent"
        border.width: g.stroke
        border.color: g.fill
        topLeftRadius: g.isTrigger ? height / 2 : Math.round(g.size * 0.24)
        topRightRadius: topLeftRadius
        bottomLeftRadius: Math.round(g.size * 0.24)
        bottomRightRadius: bottomLeftRadius
        Text {
            id: capText
            anchors.centerIn: parent
            text: g.capLabel
            color: g.fill
            font.family: VbTokens.fontTitle
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            font.pixelSize: Math.round(g.size * 0.48)
        }
    }

    // ---- Menu / view: outlined disc with an icon ----
    Rectangle {
        visible: g.isMenu
        anchors.centerIn: parent
        width: g.size; height: g.size; radius: g.size / 2
        color: "transparent"
        border.width: g.stroke
        border.color: g.fill

        // Menu: three lines (Nintendo: plus).
        Column {
            visible: g.btn === "menu" && g.family !== "nintendo"
            anchors.centerIn: parent
            spacing: Math.round(g.icon * 0.2)
            Repeater {
                model: 3
                Rectangle { width: g.icon * 0.6; height: Math.max(2, g.icon * 0.1); radius: height / 2; color: g.fill }
            }
        }
        // View: two overlapping squares (Nintendo: minus).
        Item {
            visible: g.btn === "view" && g.family !== "nintendo"
            anchors.centerIn: parent
            width: g.icon * 0.7; height: width
            Rectangle { width: parent.width * 0.65; height: width; radius: 2; color: "transparent"; border.width: Math.max(2, g.icon * 0.09); border.color: g.fill }
            Rectangle { x: parent.width * 0.35; y: x; width: parent.width * 0.65; height: width; radius: 2; color: "transparent"; border.width: Math.max(2, g.icon * 0.09); border.color: g.fill }
        }
        Rectangle {
            visible: g.family === "nintendo"
            anchors.centerIn: parent
            width: g.icon * 0.6; height: Math.max(2, g.icon * 0.12); radius: height / 2; color: g.fill
        }
        Rectangle {
            visible: g.family === "nintendo" && g.btn === "menu"
            anchors.centerIn: parent
            width: Math.max(2, g.icon * 0.12); height: g.icon * 0.6; radius: width / 2; color: g.fill
        }
    }

    // ---- D-pad: cross outline, the active axis filled ----
    Item {
        visible: g.isDpad
        anchors.centerIn: parent
        width: g.size; height: g.size
        readonly property real arm: g.size * 0.26
        Rectangle {   // vertical arm
            anchors.centerIn: parent
            width: parent.arm; height: g.size * 0.92; radius: 3
            color: g.btn === "dpad-v" ? g.fill : "transparent"
            border.width: Math.max(2, g.size * 0.05); border.color: g.fill
        }
        Rectangle {   // horizontal arm
            anchors.centerIn: parent
            width: g.size * 0.92; height: parent.arm; radius: 3
            color: g.btn === "dpad-h" ? g.fill : "transparent"
            border.width: Math.max(2, g.size * 0.05); border.color: g.fill
        }
    }

    // ---- Keyboard: keycaps with a heavier bottom edge ----
    Row {
        id: keyRow
        visible: g.kb
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.max(3, Math.round(g.size * 0.08))
        Repeater {
            model: g.kb ? g.keyLabels : []
            Item {
                readonly property int keyH: Math.round(g.size * 0.86)
                height: keyH
                width: Math.max(keyH, keyLabel.implicitWidth + Math.round(g.size * 0.4))
                Rectangle {
                    anchors.fill: parent
                    radius: Math.round(g.size * 0.2)
                    color: "transparent"
                    border.width: g.stroke
                    border.color: g.fill
                }
                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    height: Math.max(3, Math.round(g.size * 0.12))
                    color: g.fill
                    bottomLeftRadius: Math.round(g.size * 0.2)
                    bottomRightRadius: bottomLeftRadius
                }
                Text {
                    id: keyLabel
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -Math.round(g.size * 0.04)
                    text: modelData
                    color: g.fill
                    font.family: VbTokens.fontTitle
                    font.weight: Font.Bold
                    font.capitalization: Font.AllUppercase
                    font.pixelSize: Math.round(g.size * 0.46)
                }
            }
        }
    }
}
