import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Shapes 1.15
import ServerCommandManager 1.0
import StreamingPreferences 1.0
import UiSoundManager 1.0
import Vibemis.Redesign 1.0

// In-stream quick menu (TV redesign): a scrim over the stream and a full-height panel docked
// on the right, sliding in and out.
//
// Rendered offscreen by QuickMenuManager into its own QML engine, then composited into the
// stream. That engine gets its own VbTokens instance, so the sizes are scaled here from the
// surface height. Input arrives as injected keys only (Up / Down / Left / Right / Return /
// Escape, plus typed text in the "send text" view); the mouse areas are for completeness.
//
// QuickMenuManager drives this item through `currentMenu`, `executeAction()` and
// `showToastMessage()`, and every action id below must be dispatched in
// QuickMenuManager::executeAction() (scripts/check-quickmenu-invariants.sh checks key_*).
Item {
    id: quickMenu

    // "main", "clipboard", "shortcuts", "server_commands", "display" or "text_send".
    property string currentMenu: "main"

    property string toastMessage: ""
    property bool showToast: false

    // 0 = hidden (panel off to the right, no scrim), 1 = open.
    property real reveal: 0
    // True while the slide-out runs; input is ignored until the manager hides the menu.
    property bool closing: false

    // Submenu push: the content slides in from the side it comes from.
    property real pushOffset: 0
    property real pushOpacity: 1
    property int pushDir: 1
    // Row of the main menu that opened the current submenu, focused again on the way back.
    property int parentIndex: 0
    // Set while the focus cursor is moved by code (reset on open), so no focus tick plays.
    property bool silentIndex: false

    // The overlay surface is either the whole stream viewport (sizes follow its height, panel
    // docked right over a scrim) or a small fixed box (sizes stay at their 1080p values times
    // the user's interface size, and the panel fills the box).
    readonly property bool fullSurface: width >= 960
    Binding {
        target: VbTokens
        property: "viewportHeight"
        value: quickMenu.height
        when: quickMenu.fullSurface
    }

    readonly property int panelWidth: {
        var w = VbTokens.px(640)
        return (width - w < VbTokens.px(160)) ? width : w
    }
    readonly property bool docked: panelWidth < width
    readonly property bool compact: height < VbTokens.px(900)

    readonly property int rowHeight: VbTokens.px(76)
    readonly property int titleSize: VbTokens.px(64)

    // The running game's name, once QuickMenuManager exposes one (`gameName`).
    readonly property string gameName: (typeof quickMenuManager !== "undefined" && quickMenuManager
                                        && typeof quickMenuManager.gameName === "string")
                                       ? quickMenuManager.gameName : ""

    readonly property string menuTitle: {
        switch (currentMenu) {
        case "clipboard": return qsTr("Clipboard")
        case "shortcuts": return qsTr("Shortcuts")
        case "server_commands": return qsTr("Server commands")
        case "display": return qsTr("Display & input")
        case "text_send": return qsTr("Send text")
        default: return gameName.length > 0 ? gameName : qsTr("Quick menu")
        }
    }

    // Stream facts from the same source as "Stream info" (the requested stream settings).
    // Codec is left out when it is negotiated (Auto); latency is not available here.
    readonly property string streamFacts: {
        var facts = []
        var w = StreamingPreferences.width
        var h = StreamingPreferences.height
        if (w > 0 && h > 0) {
            if (w === 3840 && h === 2160)
                facts.push("4K")
            else if (w * 9 === h * 16 && [720, 1080, 1440].indexOf(h) >= 0)
                facts.push(h + "p")
            else
                facts.push(w + "×" + h)
        }
        if (StreamingPreferences.fps > 0)
            facts.push(StreamingPreferences.fps + " fps")
        switch (StreamingPreferences.videoCodecConfig) {
        case StreamingPreferences.VCC_FORCE_H264: facts.push("H.264"); break
        case StreamingPreferences.VCC_FORCE_HEVC: facts.push("HEVC"); break
        case StreamingPreferences.VCC_FORCE_AV1: facts.push("AV1"); break
        default: break
        }
        return facts.join(" · ")
    }

    // ---------------------------------------------------------------------
    //  Menus. Roles: text, action, kind ("sub" opens a submenu), gap (space above), danger.
    // ---------------------------------------------------------------------
    ListModel {
        id: mainMenuModel
        ListElement {
            // SteamOS on-screen keyboard: types straight into the stream.
            text: qsTr("Keyboard"); action: "open_steam_keyboard"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Send text"); action: "type_text"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Clipboard"); action: "menu_clipboard"; kind: "sub"; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Shortcuts"); action: "menu_shortcuts"; kind: "sub"; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Server commands"); action: "server_commands"; kind: "sub"; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Display & input"); action: "menu_display"; kind: "sub"; gap: false; danger: false
        }
        ListElement {
            // Ends the stream; the game keeps running on the host.
            text: qsTr("Disconnect"); action: "disconnect"; kind: ""; gap: true; danger: false
        }
        ListElement {
            // Quits the game on the host and returns to the Couchmis grid.
            text: qsTr("Quit game"); action: "quit"; kind: ""; gap: false; danger: true
        }
    }

    ListModel {
        id: clipboardModel
        ListElement {
            text: qsTr("Upload clipboard"); action: "clipboard_upload"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Fetch clipboard"); action: "clipboard_fetch"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Paste clipboard text"); action: "paste_clipboard"; kind: ""; gap: false; danger: false
        }
    }

    ListModel {
        id: shortcutsModel
        ListElement {
            text: qsTr("Ctrl+Alt+Del"); action: "key_ctrl_alt_del"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Alt+F4"); action: "key_alt_f4"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Super (Win)"); action: "key_super"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Esc"); action: "key_esc"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Alt+Tab"); action: "key_alt_tab"; kind: ""; gap: false; danger: false
        }
    }

    ListModel {
        id: displayModel
        ListElement {
            text: qsTr("Stream info"); action: "stream_info"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Performance stats"); action: "toggle_stats"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Mouse capture"); action: "toggle_mouse"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Keyboard capture"); action: "toggle_keyboard"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Fullscreen"); action: "toggle_fullscreen"; kind: ""; gap: false; danger: false
        }
        ListElement {
            text: qsTr("Touch overlay"); action: "toggle_touch_overlay"; kind: ""; gap: false; danger: false
        }
    }

    // Filled from ServerCommandManager when its command list refreshes.
    ListModel { id: serverCommandsModel }

    readonly property var submenus: ({
        "menu_clipboard": "clipboard",
        "menu_shortcuts": "shortcuts",
        "menu_display": "display"
    })

    function modelFor(menu) {
        switch (menu) {
        case "clipboard": return clipboardModel
        case "shortcuts": return shortcutsModel
        case "display": return displayModel
        case "server_commands": return serverCommandsModel
        default: return mainMenuModel
        }
    }

    // Short state shown right-aligned on a toggle row. Only for states with a reliable source:
    // the touch overlay preference is what the toggle flips. The stats / capture / fullscreen
    // flags in QuickMenuManager are not kept in sync with the session, so those rows show none.
    function valueFor(action) {
        if (action === "toggle_touch_overlay")
            return StreamingPreferences.enableTouchOverlay ? qsTr("On") : qsTr("Off")
        return ""
    }

    // ---------------------------------------------------------------------
    //  Input
    // ---------------------------------------------------------------------
    Keys.onPressed: function(event) {
        if (closing) {
            event.accepted = true
            return
        }
        // Text typed before the compose field has taken focus (it focuses on a short timer
        // after the view opens) lands here on the root: hand it to the field instead.
        if (currentMenu === "text_send" && !sendTextField.activeFocus
                && event.text.length > 0 && event.text.charCodeAt(0) >= 0x20
                && event.text.charCodeAt(0) !== 0x7f && event.key !== Qt.Key_Escape) {
            sendTextField.forceActiveFocus()
            sendTextField.insert(sendTextField.cursorPosition, event.text)
            event.accepted = true
            return
        }
        if (event.key === Qt.Key_Escape) {
            // Submenu: back to the main menu. Main menu: back to the game.
            goBack()
            event.accepted = true
        } else if (currentMenu === "text_send") {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                sendTypedText()
                event.accepted = true
            }
        } else if (event.key === Qt.Key_Up) {
            menuListView.decrementCurrentIndex()
            event.accepted = true
        } else if (event.key === Qt.Key_Down) {
            menuListView.incrementCurrentIndex()
            event.accepted = true
        } else if (event.key === Qt.Key_Right) {
            // Right opens the focused submenu, like a press on it.
            const item = menuListView.model.get(menuListView.currentIndex)
            if (item && item.kind === "sub")
                executeAction(item.action)
            event.accepted = true
        } else if (event.key === Qt.Key_Left) {
            if (currentMenu !== "main")
                goBack()
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            executeCurrentItem()
            event.accepted = true
        }
    }

    // ---------------------------------------------------------------------
    //  Scrim + panel
    // ---------------------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        visible: quickMenu.docked
        color: VbTokens.scrim
        opacity: quickMenu.reveal

        MouseArea {
            anchors.fill: parent
            onClicked: quickMenu.closeMenu()
        }
    }

    Rectangle {
        id: panel
        width: quickMenu.panelWidth
        height: quickMenu.height
        x: quickMenu.width - width + (1 - quickMenu.reveal) * width * 1.01
        color: VbTokens.ground
        radius: quickMenu.docked ? 0 : VbTokens.radiusWindow

        // Swallow clicks so they don't reach the scrim.
        MouseArea { anchors.fill: parent }

        Item {
            id: body
            anchors.fill: parent
            anchors.topMargin: quickMenu.compact ? VbTokens.px(40) : VbTokens.px(72)
            anchors.leftMargin: VbTokens.px(56)
            anchors.rightMargin: VbTokens.px(56)
            anchors.bottomMargin: quickMenu.compact ? VbTokens.px(32) : VbTokens.px(56)

            Item {
                id: pushLayer
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: footerRow.top
                anchors.bottomMargin: VbTokens.px(24)
                opacity: quickMenu.pushOpacity
                transform: Translate { x: quickMenu.pushOffset }

                // ---- Header: game (or submenu) name, then one line of stream facts ----
                Column {
                    id: headerBlock
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: VbTokens.px(24)
                    anchors.rightMargin: VbTokens.px(24)
                    spacing: VbTokens.px(12)

                    Text {
                        width: parent.width
                        text: quickMenu.menuTitle
                        color: VbTokens.ink
                        font.family: VbTokens.fontTitle
                        font.weight: Font.Bold
                        font.capitalization: Font.AllUppercase
                        font.pixelSize: quickMenu.titleSize
                        font.letterSpacing: VbTokens.tight(quickMenu.titleSize)
                        lineHeight: 0.92
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        visible: text.length > 0
                        text: quickMenu.streamFacts
                        color: VbTokens.ink2
                        font.family: VbTokens.fontMono
                        font.pixelSize: VbTokens.typeMeta
                        elide: Text.ElideRight
                    }
                }

                // ---- Items ----
                ListView {
                    id: menuListView
                    visible: quickMenu.currentMenu !== "text_send"
                    anchors.top: headerBlock.bottom
                    anchors.topMargin: quickMenu.compact ? VbTokens.px(28) : VbTokens.px(48)
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    // The root owns keyboard focus and drives this list from Keys.onPressed.
                    focus: false
                    clip: true
                    spacing: VbTokens.px(4)
                    boundsBehavior: Flickable.StopAtBounds
                    keyNavigationWraps: true
                    // Keep the focused row scrolled into view.
                    highlightMoveDuration: 0
                    highlightRangeMode: ListView.ApplyRange
                    preferredHighlightBegin: 0
                    preferredHighlightEnd: height

                    model: quickMenu.modelFor(quickMenu.currentMenu)

                    // The menu lives in its own engine, out of reach of the launcher's
                    // activeFocusItem hook: currentIndex is its focus cursor.
                    onCurrentIndexChanged: {
                        if (!quickMenu.silentIndex)
                            UiSoundManager.focusMoved()
                    }

                    delegate: Item {
                        id: row
                        width: ListView.view.width
                        readonly property int topGap: model.gap === true ? VbTokens.px(28) : 0
                        height: quickMenu.rowHeight + topGap

                        readonly property bool current: ListView.isCurrentItem
                        readonly property bool danger: model.danger === true
                        readonly property bool opensSubmenu: model.kind === "sub"
                        readonly property string value: quickMenu.valueFor(model.action)
                        readonly property color labelColor: current ? VbTokens.focusInk
                                                            : (danger ? VbTokens.danger : VbTokens.ink)
                        readonly property color valueColor: current ? VbTokens.focusInk : VbTokens.ink2

                        Rectangle {
                            id: rowFill
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: quickMenu.rowHeight
                            radius: VbTokens.px(18)
                            color: row.current ? VbTokens.focusBg
                                               : (rowMouse.containsMouse ? VbTokens.surface : "transparent")
                            Behavior on color {
                                ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut }
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.leftMargin: VbTokens.px(24)
                                anchors.right: trailing.left
                                anchors.rightMargin: VbTokens.px(16)
                                anchors.verticalCenter: parent.verticalCenter
                                text: model.text
                                color: row.labelColor
                                font.family: VbTokens.fontText
                                font.weight: Font.Medium
                                font.pixelSize: VbTokens.typeRow
                                elide: Text.ElideRight
                                Behavior on color {
                                    ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut }
                                }
                            }

                            Row {
                                id: trailing
                                anchors.right: parent.right
                                anchors.rightMargin: VbTokens.px(24)
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: VbTokens.px(8)

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: row.value.length > 0
                                    text: row.value
                                    color: row.valueColor
                                    font.family: VbTokens.fontText
                                    font.pixelSize: VbTokens.typeMeta
                                }

                                // Chevron: the row opens a submenu.
                                Shape {
                                    id: chevron
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: row.opensSubmenu
                                    width: VbTokens.px(28)
                                    height: width
                                    preferredRendererType: Shape.CurveRenderer
                                    ShapePath {
                                        strokeColor: row.valueColor
                                        strokeWidth: Math.max(1.5, chevron.width * 0.1)
                                        fillColor: "transparent"
                                        capStyle: ShapePath.RoundCap
                                        joinStyle: ShapePath.RoundJoin
                                        startX: chevron.width * 9 / 24; startY: chevron.height * 5 / 24
                                        PathLine { x: chevron.width * 16 / 24; y: chevron.height * 12 / 24 }
                                        PathLine { x: chevron.width * 9 / 24; y: chevron.height * 19 / 24 }
                                    }
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: menuListView.currentIndex = index
                                onClicked: {
                                    menuListView.currentIndex = index
                                    quickMenu.executeAction(model.action)
                                }
                            }
                        }
                    }
                }

                // ---- Send text: typed (keyboard or platform OSK) text goes to the host ----
                // Characters arrive from SDL_TEXTINPUT via QuickMenuManager::injectText into the
                // focused field; Enter (or Send) ships the string as a UTF-8 text event.
                Column {
                    visible: quickMenu.currentMenu === "text_send"
                    anchors.top: headerBlock.bottom
                    anchors.topMargin: quickMenu.compact ? VbTokens.px(28) : VbTokens.px(48)
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: VbTokens.px(16)

                    TextField {
                        id: sendTextField
                        width: parent.width
                        height: quickMenu.rowHeight
                        color: VbTokens.ink
                        selectionColor: VbTokens.focusBg
                        selectedTextColor: VbTokens.focusInk
                        font.family: VbTokens.fontText
                        font.pixelSize: VbTokens.typeRow
                        verticalAlignment: TextInput.AlignVCenter
                        selectByMouse: true
                        clip: true
                        leftPadding: VbTokens.px(24)
                        rightPadding: VbTokens.px(24)
                        topPadding: 0
                        bottomPadding: 0
                        background: Rectangle {
                            color: VbTokens.surface
                            radius: VbTokens.px(18)
                            border.width: VbTokens.focusRingWidth
                            border.color: sendTextField.activeFocus ? VbTokens.ink : VbTokens.line
                        }
                        onActiveFocusChanged: {
                            if (typeof quickMenuManager !== 'undefined')
                                quickMenuManager.setTextInputActive(activeFocus)
                        }
                        onAccepted: quickMenu.sendTypedText()

                        // Own placeholder: the Material style floats its built-in one over the border.
                        Text {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: sendTextField.leftPadding
                            anchors.rightMargin: sendTextField.rightPadding
                            anchors.verticalCenter: parent.verticalCenter
                            visible: sendTextField.length === 0 && sendTextField.preeditText.length === 0
                            text: qsTr("Type text to send…")
                            color: VbTokens.ink2
                            font: sendTextField.font
                            elide: Text.ElideRight
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: VbTokens.px(16)

                        Rectangle {
                            id: sendButton
                            readonly property bool enabled_: sendTextField.text.length > 0
                            width: parent.width - clearButton.width - parent.spacing
                            height: VbTokens.px(64)
                            radius: VbTokens.px(18)
                            color: VbTokens.focusBg
                            opacity: enabled_ ? 1 : VbTokens.disabledOpacity
                            Text {
                                anchors.centerIn: parent
                                text: qsTr("Send")
                                color: VbTokens.focusInk
                                font.family: VbTokens.fontText
                                font.weight: Font.Medium
                                font.pixelSize: VbTokens.typeRow
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: sendButton.enabled_
                                onClicked: quickMenu.sendTypedText()
                            }
                        }

                        Rectangle {
                            id: clearButton
                            width: clearLabel.implicitWidth + VbTokens.px(48)
                            height: VbTokens.px(64)
                            radius: VbTokens.px(18)
                            color: VbTokens.surface2
                            Text {
                                id: clearLabel
                                anchors.centerIn: parent
                                text: qsTr("Clear")
                                color: VbTokens.ink
                                font.family: VbTokens.fontText
                                font.weight: Font.Medium
                                font.pixelSize: VbTokens.typeRow
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: sendTextField.text = ""
                            }
                        }
                    }
                }
            }

            // ---- Toast: transient feedback, above the footer ----
            Rectangle {
                id: toastNotification
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: footerRow.top
                anchors.bottomMargin: VbTokens.px(24) + (quickMenu.showToast ? 0 : VbTokens.px(12))
                height: Math.max(VbTokens.px(64), toastText.implicitHeight + VbTokens.px(24))
                radius: VbTokens.px(18)
                color: VbTokens.surface2
                opacity: quickMenu.showToast ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    NumberAnimation { duration: VbTokens.motionFade; easing.type: VbTokens.easeOut }
                }
                Behavior on anchors.bottomMargin {
                    NumberAnimation { duration: VbTokens.motionFade; easing.type: VbTokens.easeOut }
                }

                Text {
                    id: toastText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: VbTokens.px(24)
                    anchors.rightMargin: VbTokens.px(24)
                    anchors.verticalCenter: parent.verticalCenter
                    text: quickMenu.toastMessage
                    color: VbTokens.ink
                    font.family: VbTokens.fontText
                    font.pixelSize: VbTokens.typeMeta
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }

            // ---- Footer hints ----
            Row {
                id: footerRow
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.leftMargin: VbTokens.px(24)
                spacing: VbTokens.px(44)

                FooterHint {
                    btn: "south"
                    label: quickMenu.currentMenu === "text_send" ? qsTr("Send") : qsTr("Select")
                    primary: true
                    onActivated: {
                        if (quickMenu.closing) return
                        if (quickMenu.currentMenu === "text_send")
                            quickMenu.sendTypedText()
                        else
                            quickMenu.executeCurrentItem()
                    }
                }
                FooterHint {
                    btn: "east"
                    label: quickMenu.currentMenu === "main" ? qsTr("Back to game") : qsTr("Back")
                    primary: false
                    onActivated: {
                        if (!quickMenu.closing)
                            quickMenu.goBack()
                    }
                }
            }
        }
    }

    // Glyph + condensed caps label; clickable.
    component FooterHint: Item {
        id: hint
        property string btn: "south"
        property string label: ""
        property bool primary: false
        signal activated()

        implicitWidth: hintRow.implicitWidth
        implicitHeight: hintRow.implicitHeight

        Row {
            id: hintRow
            spacing: VbTokens.px(16)
            VbGlyph {
                anchors.verticalCenter: parent.verticalCenter
                btn: hint.btn
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: hint.label
                color: hint.primary ? VbTokens.ink : VbTokens.ink2
                font.family: VbTokens.fontTitle
                font.weight: Font.DemiBold
                font.capitalization: Font.AllUppercase
                font.pixelSize: VbTokens.typeHint
                font.letterSpacing: VbTokens.typeHint * 0.01
            }
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -VbTokens.px(8)
            cursorShape: Qt.PointingHandCursor
            onClicked: hint.activated()
        }
    }

    // ---------------------------------------------------------------------
    //  Motion
    // ---------------------------------------------------------------------
    NumberAnimation {
        id: openAnim
        target: quickMenu
        property: "reveal"
        to: 1
        duration: VbTokens.motionOverlayIn
        easing.type: VbTokens.easeOutStrong
    }

    NumberAnimation {
        id: closeAnim
        target: quickMenu
        property: "reveal"
        to: 0
        duration: VbTokens.motionOverlayOut
        easing.type: VbTokens.easeIn
        onFinished: quickMenu.hideNow()
    }

    ParallelAnimation {
        id: pushAnim
        NumberAnimation {
            target: quickMenu
            property: "pushOffset"
            to: 0
            duration: VbTokens.motionPush
            easing.type: VbTokens.easeOutStrong
        }
        NumberAnimation {
            target: quickMenu
            property: "pushOpacity"
            to: 1
            duration: VbTokens.motionPush
            easing.type: VbTokens.easeOut
        }
    }

    onCurrentMenuChanged: {
        if (VbTokens.motionPush <= 0) {
            pushOffset = 0
            pushOpacity = 1
            return
        }
        pushOffset = pushDir * VbTokens.px(48)
        pushOpacity = 0
        pushAnim.restart()
        pushDir = 1
    }

    function open() {
        closing = false
        closeAnim.stop()
        if (VbTokens.motionOverlayIn <= 0) {
            openAnim.stop()
            reveal = 1
        } else if (reveal < 1 && !openAnim.running) {
            openAnim.start()
        }
    }

    // Back to the hidden state at once (the manager already stopped rendering).
    function resetClosed() {
        openAnim.stop()
        closeAnim.stop()
        pushAnim.stop()
        closeTimer.stop()
        closing = false
        reveal = 0
        pushOffset = 0
        pushOpacity = 1
        showToast = false
    }

    function hideNow() {
        if (typeof quickMenuManager !== 'undefined')
            quickMenuManager.hide()
        closing = false
    }

    Connections {
        target: typeof quickMenuManager !== 'undefined' ? quickMenuManager : null
        function onVisibilityChanged() {
            if (quickMenuManager.isVisible) {
                // Each opening starts on the first row of the main menu.
                pushAnim.stop()
                quickMenu.pushOffset = 0
                quickMenu.pushOpacity = 1
                quickMenu.silentIndex = true
                menuListView.currentIndex = 0
                quickMenu.silentIndex = false
                quickMenu.open()
            } else {
                quickMenu.resetClosed()
            }
        }
    }

    // ---------------------------------------------------------------------
    //  Toasts and timers
    // ---------------------------------------------------------------------
    Timer {
        id: toastTimer
        interval: 2000
        onTriggered: showToast = false
    }

    Timer {
        id: closeTimer
        interval: 1000
        onTriggered: closeMenu()
    }

    Timer {
        id: sendTextFocusTimer
        interval: 50
        onTriggered: sendTextField.forceActiveFocus()
    }

    Connections {
        target: quickMenuManager.serverCommandManager
        function onCommandsRefreshed() {
            console.log("Server commands refreshed, updating model...");
            serverCommandsModel.clear();
            var commandIds = quickMenuManager.serverCommandManager.getAvailableCommands();
            for (let i = 0; i < commandIds.length; i++) {
                const commandId = commandIds[i];
                serverCommandsModel.append({
                    text: quickMenuManager.serverCommandManager.getCommandName(commandId),
                    action: commandId, // the command id is the action
                    kind: "",
                    gap: false,
                    danger: false
                });
            }
            console.log("Server commands model updated with", serverCommandsModel.count, "commands");
        }
        function onCommandExecuted(commandId, success, result) {
            showActionFeedback(success ? "Command '" + commandId + "' executed successfully" : "Command '" + commandId + "' failed: " + result);
        }
    }

    // ---------------------------------------------------------------------
    //  Actions
    // ---------------------------------------------------------------------
    function enterMenu(menu) {
        if (currentMenu === "main")
            parentIndex = menuListView.currentIndex
        pushDir = 1
        currentMenu = menu
    }

    function returnToMain() {
        if (currentMenu === "main")
            return
        pushDir = -1
        currentMenu = "main"
        // The text field (now hidden) may hold focus: give it back to the root.
        quickMenu.forceActiveFocus()
        menuListView.currentIndex = parentIndex
        menuListView.positionViewAtIndex(parentIndex, ListView.Contain)
    }

    // B / Esc / the "Back" hint: submenu -> main menu, main menu -> game.
    function goBack() {
        if (currentMenu === "main") {
            closeMenu()
            return
        }
        if (currentMenu === "text_send" && typeof quickMenuManager !== 'undefined')
            quickMenuManager.setTextInputActive(false)
        returnToMain()
    }

    // Ship the field contents to the host and return to the main menu.
    function sendTypedText() {
        if (typeof quickMenuManager === 'undefined') return
        if (sendTextField.text.length > 0) {
            quickMenuManager.sendText(sendTextField.text)
            sendTextField.text = ""
        }
        quickMenuManager.setTextInputActive(false)
        returnToMain()
    }

    function closeMenuDelayed() {
        closeTimer.restart();
    }

    // Slide out, then hide (the manager stops compositing the menu as soon as it hides).
    function closeMenu() {
        if (closing)
            return
        closeTimer.stop()
        if (typeof quickMenuManager === 'undefined')
            return
        quickMenuManager.setTextInputActive(false)   // leave text mode
        openAnim.stop()
        if (VbTokens.motionOverlayOut <= 0 || reveal <= 0) {
            reveal = 0
            hideNow()
            return
        }
        closing = true
        closeAnim.restart()
    }

    function executeCurrentItem() {
        var currentItem = menuListView.model.get(menuListView.currentIndex)
        if (currentItem) {
            executeAction(currentItem.action)
        }
    }

    function executeAction(action) {
        console.log("Executing action:", action)

        // Activation blip: one funnel for injected A/Enter and clicks alike.
        UiSoundManager.activated()

        // Navigation
        if (action === "type_text") {
            enterMenu("text_send")
            // Focus the field so injected text lands in it (deferred so it is visible).
            sendTextFocusTimer.restart()
            return;
        }
        if (submenus[action] !== undefined) {
            enterMenu(submenus[action])
            return;
        }
        if (action === "server_commands") {
            if (quickMenuManager.serverCommandManager && quickMenuManager.serverCommandManager.hasPermission) {
                enterMenu("server_commands");
            } else {
                showActionFeedback("Server commands not available or no permission");
                closeMenuDelayed();
            }
            return;
        } else { // It might be a server command
            for (let i = 0; i < serverCommandsModel.count; i++) {
                if (serverCommandsModel.get(i).action === action) {
                    if (quickMenuManager.serverCommandManager) {
                        quickMenuManager.serverCommandManager.executeCommand(action);
                        closeMenuDelayed();
                    }
                    return;
                }
            }
        }

        showActionFeedback(action)

        if (typeof quickMenuManager !== 'undefined') {
            quickMenuManager.executeAction(action)
        }

        // Close after the action (navigation returned above).
        closeMenuDelayed();
    }

    function showActionFeedback(action) {
        var message = ""
        switch(action) {
            case "disconnect":
                message = "Disconnecting from server..."
                break
            case "quit":
                message = "Quitting session..."
                break
            case "server_restart":
                message = quickMenuManager.hasServerCommands ? "Restarting server..." : "Server commands not available"
                break
            case "server_shutdown":
                message = quickMenuManager.hasServerCommands ? "Shutting down server..." : "Server commands not available"
                break
            case "server_suspend":
                message = quickMenuManager.hasServerCommands ? "Suspending server..." : "Server commands not available"
                break
            case "clipboard_upload":
                message = "Uploading clipboard to server..."
                break
            case "clipboard_fetch":
                message = "Fetching clipboard from server..."
                break
            case "toggle_stats":
                message = "Toggling performance stats..."
                break
            case "toggle_mouse":
                message = "Toggling mouse capture..."
                break
            case "toggle_keyboard":
                message = "Toggling keyboard capture..."
                break
            case "toggle_fullscreen":
                message = "Toggling fullscreen..."
                break
            case "toggle_touch_overlay":
                message = "Toggling touch overlay..."
                break
            case "open_steam_keyboard":
                message = "Opening Steam keyboard..."
                break
            default:
                message = "Executing action..."
        }

        if (message) {
            toastMessage = message
            showToast = true
            toastTimer.restart()
        }
    }

    // Show an arbitrary toast string (called from C++ QuickMenuManager::showToast).
    function showToastMessage(message) {
        if (message) {
            toastMessage = message
            showToast = true
            toastTimer.restart()
        }
    }

    Component.onCompleted: {
        focus = true
        currentMenu = "main"  // Always start with the main menu
        open()

        if (quickMenuManager.serverCommandManager) {
            console.log("QuickMenu: Refreshing server commands on open");
            quickMenuManager.serverCommandManager.refreshCommands();
        }
    }
}
