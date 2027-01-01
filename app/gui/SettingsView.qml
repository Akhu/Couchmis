import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import QtQuick.Window 2.15

import StreamingPreferences 1.0
import ComputerManager 1.0
import SdlGamepadKeyNavigation 1.0
import SystemProperties 1.0
import ClipboardManager 1.0
import ServerCommandManager 1.0
import AutoUpdateChecker 1.0
import UiSoundManager 1.0

import Vibemis.Redesign 1.0

Item {
    id: settingsPage
    objectName: qsTr("Settings")

    // LB/RB category flips change `category` without moving item focus,
    // so the launcher-wide focus tick (main.qml) never fires for them — tick here.
    onCategoryChanged: UiSoundManager.focusMoved()

    // TV layout: a category rail on the left (screen title + one row per category) and a
    // scrollable panel (settingsFlick) that shows one category's groups at a time, gated by
    // `category`. Every group keeps its StreamingPreferences / ComputerManager /
    // SystemProperties bindings; only the container and the shared row styling changed.
    property int category: 7

    signal languageChanged()

    // ---- Sidebar -> content focus transfer. D-pad RIGHT on a sidebar row moves
    // active focus to the first focusable control of the visible category, mirroring the
    // toolbar->grid transfer in main.qml (stackView.currentItem.forceActiveFocus(Qt.TabFocus)).
    // Search order is declaration order inside the panel columns, and hidden categories'
    // GroupBoxes are skipped via the visible check, so this lands on the visible page.
    function focusContentPane() {
        var target = findFirstFocusable(settingsFlick.contentItem)
        if (target) {
            target.forceActiveFocus(Qt.TabFocus)
        }
    }

    function findFirstFocusable(item) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i]
            if (!child.visible || !child.enabled) {
                continue
            }
            if (child.activeFocusOnTab) {
                return child
            }
            var nested = findFirstFocusable(child)
            if (nested) {
                return nested
            }
        }
        return null
    }

    // ---- Shared pieces of the TV settings look. Every category is built from these, so the
    // whole page follows the theme (VbTokens.light) and the interface size (VbTokens.px). ----

    // Rows sit flush with the content text; their fill bleeds this far into the gutter on
    // both sides, so focusing a row never shifts its text. (The inline components below use
    // the same VbTokens.px(32) directly: they cannot see this page's ids.)
    readonly property int rowInset: VbTokens.px(32)

    // A settings group: no box, no border. The group title is a VbSectionHeader inside it and
    // groups are separated by whitespace (the panel column's spacing).
    component VbSettingsCard: GroupBox {
        padding: 0
        topPadding: 0
        bottomPadding: 0
        label: Item {}
        background: Item {}
        font.family: VbTokens.fontText
        font.pixelSize: VbTokens.typeMeta
    }

    // Group title: small condensed caps in the secondary ink.
    component VbSectionHeader: Text {
        width: parent.width
        font.family: VbTokens.fontTitle
        font.weight: Font.Bold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: VbTokens.tight(VbTokens.typeHint)
        font.pixelSize: VbTokens.typeHint
        color: VbTokens.ink2
        topPadding: VbTokens.px(8)
        bottomPadding: VbTokens.px(12)
        wrapMode: Text.Wrap
    }

    // On/off row: label (and optional one-line description) left, switch right. The focused
    // row takes the inverse fill. Each usage keeps its own checked / onCheckedChanged /
    // visible / enabled bindings and ToolTip.
    component VbToggleRow: CheckBox {
        id: toggleRoot
        property string description: ""
        readonly property bool lit: activeFocus

        width: parent.width
        implicitHeight: Math.max(VbTokens.rowH, toggleText.implicitHeight + VbTokens.px(28))
        height: implicitHeight
        padding: 0
        topInset: 0
        bottomInset: 0
        leftInset: -VbTokens.px(32)
        rightInset: -VbTokens.px(32)
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        opacity: enabled ? 1.0 : VbTokens.disabledOpacity

        // Activation blip on user toggles only — toggled() never fires
        // for programmatic checked changes (the pref-binding churn at load).
        // Connections so a future instance-level onToggled can't override it.
        Connections {
            target: toggleRoot
            function onToggled() {
                UiSoundManager.activated()
            }
        }

        indicator: Item {}
        background: Rectangle {
            radius: VbTokens.radiusRow
            color: toggleRoot.lit ? VbTokens.focusBg
                 : toggleRoot.hovered ? VbTokens.surface : "transparent"
            Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
        }
        contentItem: Item {
            implicitHeight: toggleText.implicitHeight
            Column {
                id: toggleText
                anchors.left: parent.left
                anchors.right: toggleSwitch.left
                anchors.rightMargin: VbTokens.px(32)
                anchors.verticalCenter: parent.verticalCenter
                spacing: VbTokens.px(4)
                Text {
                    width: parent.width
                    text: toggleRoot.text
                    font.family: VbTokens.fontText
                    font.weight: Font.Medium
                    font.pixelSize: VbTokens.typeRow
                    color: toggleRoot.lit ? VbTokens.focusInk : VbTokens.ink
                    wrapMode: Text.Wrap
                }
                Text {
                    width: parent.width
                    visible: toggleRoot.description !== ""
                    text: toggleRoot.description
                    font.family: VbTokens.fontText
                    font.pixelSize: VbTokens.typeHelp
                    color: toggleRoot.lit ? VbTokens.focusInk : VbTokens.ink2
                    opacity: toggleRoot.lit ? 0.8 : 1
                    wrapMode: Text.Wrap
                }
            }
            Rectangle {
                id: toggleSwitch
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: VbTokens.px(64)
                height: VbTokens.px(36)
                radius: height / 2
                color: toggleRoot.checked ? VbTokens.live
                     : toggleRoot.lit ? Qt.rgba(0.5, 0.5, 0.5, 0.35) : VbTokens.surface2
                Behavior on color { ColorAnimation { duration: VbTokens.motionFocus } }
                Rectangle {
                    width: VbTokens.px(28)
                    height: width
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    x: toggleRoot.checked ? parent.width - width - VbTokens.px(4) : VbTokens.px(4)
                    color: "#FFFFFF"
                    border.width: VbTokens.light ? 1 : 0
                    border.color: Qt.rgba(0, 0, 0, 0.14)
                    Behavior on x { NumberAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
                }
            }
        }
    }

    // TV choice row: label left, value right. Left / Right step through `options` (clamped),
    // Return / Enter / A / a click cycle. The focused row takes the inverse fill and shows a
    // small d-pad glyph next to the value. The owner writes the preference in onPicked.
    component VbChoiceRow: AbstractButton {
        id: choiceRoot
        property var options: []
        property int current: 0
        property string help: ""
        // Read by the hint bar: show "Change" while one of these holds focus.
        readonly property bool vbChangeable: true
        readonly property bool lit: activeFocus
        signal picked(int index)

        function step(delta, wrap) {
            var n = options.length
            if (n === 0) {
                return
            }
            var next = current + delta
            next = wrap ? (next + n) % n : Math.max(0, Math.min(n - 1, next))
            if (next !== current) {
                picked(next)
                UiSoundManager.activated()
            }
        }

        width: parent.width
        implicitHeight: Math.max(VbTokens.rowH, choiceLabel.implicitHeight + VbTokens.px(28))
        height: implicitHeight
        padding: 0
        leftInset: -VbTokens.px(32)
        rightInset: -VbTokens.px(32)
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus

        // Space (gamepad A in settings nav mode) and mouse clicks land here.
        onClicked: step(1, true)
        Keys.onReturnPressed: function(event) { step(1, true); event.accepted = true }
        Keys.onEnterPressed: function(event) { step(1, true); event.accepted = true }
        // Accepted even at the ends so Left never bounces focus back to the category rail
        // in the middle of adjusting a value.
        Keys.onLeftPressed: function(event) { step(-1, false); event.accepted = true }
        Keys.onRightPressed: function(event) { step(1, false); event.accepted = true }

        background: Rectangle {
            radius: VbTokens.radiusRow
            color: choiceRoot.lit ? VbTokens.focusBg
                 : choiceRoot.hovered ? VbTokens.surface : "transparent"
            Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
        }
        contentItem: Item {
            implicitHeight: Math.max(choiceLabel.implicitHeight, choiceValue.implicitHeight)
            Text {
                id: choiceLabel
                anchors.left: parent.left
                anchors.right: choiceValueRow.left
                anchors.rightMargin: VbTokens.px(32)
                anchors.verticalCenter: parent.verticalCenter
                text: choiceRoot.text
                font.family: VbTokens.fontText
                font.weight: Font.Medium
                font.pixelSize: VbTokens.typeRow
                color: choiceRoot.lit ? VbTokens.focusInk : VbTokens.ink
                elide: Text.ElideRight
            }
            Row {
                id: choiceValueRow
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: VbTokens.px(18)
                Text {
                    id: choiceValue
                    anchors.verticalCenter: parent.verticalCenter
                    text: choiceRoot.options[choiceRoot.current] !== undefined
                          ? choiceRoot.options[choiceRoot.current] : ""
                    font.family: VbTokens.fontText
                    font.pixelSize: VbTokens.typeMeta
                    color: choiceRoot.lit ? VbTokens.focusInk : VbTokens.ink2
                }
                VbGlyph {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: choiceRoot.lit
                    btn: "dpad-h"
                    size: VbTokens.px(40)
                    inverted: true
                }
            }
        }
    }

    // Full-bleed window background.
    Rectangle { anchors.fill: parent; color: VbTokens.ground }

    // StackView attached handlers must stay on the pushed page (the Item root).
    StackView.onActivated: {
        // This enables Tab and BackTab based navigation rather than arrow keys.
        // It is required to shift focus between controls on the settings page.
        SdlGamepadKeyNavigation.setUiNavMode(true)
        StreamingPreferences.setMicrophoneMonitorActive(true)

        // Keep focus on the active category even when Steam Input attaches late.
        if (sidebarRepeater.count > 0) {
            var firstRow = sidebarRepeater.itemAt(settingsPage.category)
            if (firstRow) {
                firstRow.forceActiveFocus(Qt.TabFocus)
            }
        }
    }

    StackView.onDeactivating: {
        SdlGamepadKeyNavigation.setUiNavMode(false)
        StreamingPreferences.setMicrophoneMonitorActive(false)

        // Save the prefs so the Session can observe the changes
        StreamingPreferences.save()
    }

    Component.onDestruction: {
        // Also save preferences on destruction, since we won't get a
        // deactivating callback if the user just closes Moonlight
        StreamingPreferences.setMicrophoneMonitorActive(false)
        StreamingPreferences.save()
    }

    // BL-2698: onDestruction above never runs in the AppImage. main() _exit()s
    // straight after the event loop (BL-2266) and skips QML engine teardown, so
    // quitting while Settings is open (window close, Steam ending the game,
    // SIGTERM, the updater's install-and-relaunch) silently dropped every change
    // made on this page. aboutToQuit is emitted inside exec(), before that
    // _exit, and this handler only exists while the Settings page does.
    Connections {
        target: Qt.application
        function onAboutToQuit() {
            StreamingPreferences.save()
        }
    }

    // ---- Redesign: LB/RB switch category (matches the hint bar below) ----
    // SdlGamepadKeyNavigation forwards the shoulder buttons as Key_MediaPrevious (LB) /
    // Key_MediaNext (RB) — see sdlgamepadkeynavigation.cpp. The handler lives on the page root, so
    // a shoulder press from any focused sidebar row or control bubbles up here (unhandled key
    // events propagate to ancestors — the same path main.qml uses for ☰/Start). The category is
    // clamped to the sidebar's range with no wrap. Other screens don't bind these keys, so the
    // shoulder buttons are a harmless no-op there.
    // Switching category must ALSO move keyboard/gamepad focus onto the newly
    // selected sidebar row. Selection (`category`) and focus (`activeFocus`) were two
    // independent states, so LB/RB moved the selected-row ring while the focus ring stayed
    // on the old row (or the d-pad/stick moved focus while selection stayed) — you could see
    // TWO accent rings at once. focusCategoryRow() keeps them locked together: exactly one row
    // is ever both selected and focused.
    function focusCategoryRow(idx) {
        settingsPage.category = idx
        var row = sidebarRepeater.itemAt(idx)
        if (row) {
            row.forceActiveFocus()
        }
    }

    Keys.onPressed: {
        if (event.key === Qt.Key_MediaPrevious) {
            focusCategoryRow(Math.max(0, settingsPage.category - 1))
            event.accepted = true
        }
        else if (event.key === Qt.Key_MediaNext) {
            focusCategoryRow(Math.min(sidebarRepeater.count - 1, settingsPage.category + 1))
            event.accepted = true
        }
    }

    // ---- Category rail: the screen title, then one row per category. The selected category
    // has a surface fill; the row holding keyboard / gamepad focus takes the inverse fill
    // (selection follows focus, so that is always the selected row). The list scrolls when
    // it does not fit (large interface sizes on short screens). ----
    readonly property int railTop: VbTokens.px(16)
    readonly property int railTitleGap: VbTokens.px(40)
    // The settings panel starts level with the first category row.
    readonly property int contentTop: railTop + railTitle.height + railTitleGap

    function ensureRailRowVisible(row) {
        var y = row.mapToItem(sidebarColumn, 0, 0).y
        var to = railFlick.contentY
        if (y < railFlick.contentY) {
            to = y
        }
        else if (y + row.height > railFlick.contentY + railFlick.height) {
            to = Math.min(y + row.height - railFlick.height,
                          Math.max(0, railFlick.contentHeight - railFlick.height))
        }
        if (to !== railFlick.contentY) {
            railScroll.stop()
            railScroll.from = railFlick.contentY
            railScroll.to = to
            railScroll.start()
        }
    }

    Item {
        id: sidebar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.leftMargin: VbTokens.safeX
        anchors.bottom: hintBar.top
        width: VbTokens.px(400)
        z: 2

        Text {
            id: railTitle
            y: settingsPage.railTop
            width: parent.width
            text: qsTr("Settings")
            font.family: VbTokens.fontTitle
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            font.letterSpacing: VbTokens.tight(VbTokens.typeScreen)
            font.pixelSize: VbTokens.typeScreen
            lineHeight: 0.92
            color: VbTokens.ink
            elide: Text.ElideRight
        }

        Flickable {
            id: railFlick
            anchors.top: railTitle.bottom
            anchors.topMargin: settingsPage.railTitleGap
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            contentWidth: width
            contentHeight: sidebarColumn.height
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            NumberAnimation {
                id: railScroll
                target: railFlick
                property: "contentY"
                duration: VbTokens.motionFocus
                easing.type: VbTokens.easeOut
            }

        Column {
            id: sidebarColumn
            width: railFlick.width
            spacing: VbTokens.px(8)

            Repeater {
                id: sidebarRepeater
                model: [
                    { label: qsTr("Video") },
                    { label: qsTr("Audio") },
                    { label: qsTr("Input & gamepad") },
                    { label: qsTr("Streaming") },
                    { label: qsTr("Interface") },
                    { label: qsTr("Advanced") },
                    { label: SystemProperties.displayServer === "macOS" ? qsTr("Mac") : SystemProperties.displayServer === "Windows" ? qsTr("Handheld") : qsTr("Steam Deck") },
                    { label: qsTr("Couch Mode") }
                ]
                delegate: Button {
                    id: catButton
                    width: sidebarColumn.width
                    height: VbTokens.px(72)
                    padding: 0
                    leftPadding: VbTokens.px(24)
                    rightPadding: VbTokens.px(24)
                    topInset: 0
                    bottomInset: 0
                    leftInset: 0
                    rightInset: 0
                    readonly property bool selected: settingsPage.category === index

                    background: Rectangle {
                        radius: VbTokens.px(18)
                        color: catButton.activeFocus ? VbTokens.focusBg
                             : (catButton.selected || catButton.hovered) ? VbTokens.surface : "transparent"
                        Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
                    }

                    contentItem: Text {
                        text: modelData.label
                        font.family: VbTokens.fontText
                        font.pixelSize: VbTokens.px(28)
                        font.weight: catButton.selected ? Font.Medium : Font.Normal
                        color: catButton.activeFocus ? VbTokens.focusInk
                             : catButton.selected ? VbTokens.ink : VbTokens.ink2
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }

                    // onClicked fires on mouse/touch, Return/Space, and gamepad Ⓐ (UI nav mode).
                    onClicked: { settingsPage.category = index; settingsPage.focusContentPane() }

                    // v2 — the v1 stale-flag redirect proved unreliable on device (the
                    // Advanced-jump reproduced from EVERY category): only the CURRENT
                    // category's row participates in the Tab focus chain. A BackTab escaping the
                    // content pane (d-pad UP at a pane-section top in UI-nav mode) can therefore
                    // only ever land on THIS category's row — never "Advanced" — so the surprise
                    // pane switch is structurally impossible. LB/RB, clicks and the key handlers
                    // below use forceActiveFocus/clicks, which ignore activeFocusOnTab.
                    activeFocusOnTab: index === settingsPage.category

                    // Selection follows focus. When the d-pad/left-stick or a mouse
                    // moves focus onto this row, make it the selected category — so the selected
                    // ring and the focus ring are always the SAME row (no two-rings-at-once).
                    onActiveFocusChanged: {
                        if (activeFocus) {
                            settingsPage.category = index
                            settingsPage.ensureRailRowVisible(catButton)
                        }
                    }

                    // Explicit vertical nav. Keyboard arrows AND the gamepad's
                    // UI-nav Tab/Shift+Tab are stepped here (Keys handlers run before default
                    // tab handling), since non-current rows are no longer in the tab chain.
                    //
                    // REGRESSION LESSON ("Up completely broken"): UiNav
                    // d-pad UP arrives as Key_Tab WITH ShiftModifier (sdlgamepadkeynavigation
                    // sendKey(Key_Tab, ShiftModifier)) — NOT Key_Backtab. Keys.onTabPressed
                    // matches Key_Tab regardless of modifiers, so a naive onTab/onBacktab pair
                    // made Up step DOWN. Direction must come from the modifier.
                    // Up at the TOP row (Video) escapes to the toolbar instead of
                    // self-focusing (focusCategoryRow(0) on row 0 consumed the press and made
                    // the toolbar unreachable by d-pad — a launch blocker). Leaving
                    // the event unaccepted lets the default BackTab chain walk out of the
                    // sidebar (this row is the only tab-focusable one, so chain-previous is
                    // the toolbar).
                    Keys.onUpPressed: {
                        if (index === 0) {
                            event.accepted = false
                        }
                        else {
                            settingsPage.focusCategoryRow(index - 1)
                        }
                    }
                    Keys.onDownPressed: settingsPage.focusCategoryRow(Math.min(sidebarRepeater.count - 1, index + 1))
                    Keys.onPressed: {
                        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                            var backwards = (event.key === Qt.Key_Backtab)
                                            || (event.modifiers & Qt.ShiftModifier)
                            if (backwards && index === 0) {
                                event.accepted = false   // escape to the toolbar
                                return
                            }
                            settingsPage.focusCategoryRow(backwards
                                ? index - 1
                                : Math.min(sidebarRepeater.count - 1, index + 1))
                            event.accepted = true
                        }
                    }

                    // D-pad RIGHT (sent as Key_Right by SdlGamepadKeyNavigation even in
                    // UI nav mode) enters the content pane: select this row's category, then move
                    // focus to its first control. Without this, RIGHT was a dead key on the sidebar.
                    Keys.onRightPressed: {
                        settingsPage.category = index
                        settingsPage.focusContentPane()
                    }
                }
            }
        }
        }
    }

    // ---- Panel: the two settings columns, scrollable (redesign). The flickable-specific
    // logic (bounds, content sizing, autoscroll-to-focus, scrollbar) lives here so bare
    // contentY / contentItem / contentHeight / height resolve to settingsFlick. ----
    Flickable {
        id: settingsFlick
        anchors.top: parent.top
        anchors.left: sidebar.right
        anchors.leftMargin: VbTokens.px(96)
        anchors.right: parent.right
        anchors.rightMargin: VbTokens.safeX
        anchors.bottom: hintBar.top
        clip: true

        boundsBehavior: Flickable.OvershootBounds
        // Hold a press briefly so a vertical drag that starts on a control (slider,
        // combo box, checkbox) scrolls the panel instead of being swallowed by that
        // control. Only vertical drags are claimed (contentWidth == width), so a
        // horizontal slider drag still reaches the slider.
        pressDelay: 100

        // Symmetric return path: unhandled d-pad LEFT from any focused content
        // control bubbles up here and returns focus to the selected sidebar row. Controls
        // that consume Left themselves (e.g. Slider value adjustment, text fields in
        // dialogs) are unaffected because they accept the event before it propagates.
        Keys.onLeftPressed: {
            var row = sidebarRepeater.itemAt(settingsPage.category)
            if (row) {
                row.forceActiveFocus(Qt.TabFocus)
            }
        }

        // Keyboard arrows Up / Down walk the panel like the gamepad d-pad does (UI nav mode
        // sends Tab / Shift+Tab for those). Controls that use Up / Down themselves (an open
        // combo popup) accept the key before it gets here.
        Keys.onUpPressed: function(event) { settingsFlick.walkFocus(false); event.accepted = true }
        Keys.onDownPressed: function(event) { settingsFlick.walkFocus(true); event.accepted = true }
        // Return / Enter confirm on a keyboard: flip a switch, press a button.
        // (Gamepad A arrives as Space in settings nav mode, which the controls handle
        // themselves; controls that take Return themselves accept it before it gets here.)
        Keys.onReturnPressed: function(event) { event.accepted = settingsFlick.activateFocused() }
        Keys.onEnterPressed: function(event) { event.accepted = settingsFlick.activateFocused() }
        function activateFocused() {
            var it = Window.activeFocusItem
            if (!it || !it.enabled) {
                return false
            }
            // Combo boxes handle Return / Space themselves (opening the popup from here would
            // be closed again by the combo's own key-release handling).
            if (it.popup !== undefined && it.textRole !== undefined) {
                return false
            }
            if (it.checkable === true && typeof it.toggle === "function") {
                it.toggle()
                it.toggled()
                it.clicked()
                return true
            }
            if (typeof it.clicked === "function") {
                it.clicked()
                return true
            }
            return false
        }
        function walkFocus(forward) {
            var item = Window.activeFocusItem
            if (!item) {
                return
            }
            var next = item.nextItemInFocusChain(forward)
            if (next) {
                next.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason)
            }
        }

        contentWidth: settingsFlick.width
        // Columns now stack vertically (settingsColumn2 anchors under settingsColumn1), so the
        // visible category's height is the sum of both columns (each auto-sizes to its visible
        // children only).
        contentHeight: settingsColumn1.height + settingsColumn2.height + VbTokens.px(64)

        ScrollBar.vertical: ScrollBar {
            anchors {
                left: parent.right
                leftMargin: VbTokens.px(16)
            }
        }

        function isChildOfFlickable(item) {
            while (item) {
                if (item.parent === contentItem) {
                    return true
                }

                item = item.parent
            }
            return false
        }

        NumberAnimation on contentY {
            id: autoScrollAnimation
            duration: VbTokens.motionFocus
            easing.type: VbTokens.easeOut
        }

        Window.onActiveFocusItemChanged: {
            var item = Window.activeFocusItem
            if (item) {
                // Ignore non-child elements like the toolbar buttons / header / sidebar rows
                if (!isChildOfFlickable(item)) {
                    return
                }

                // Map the focus item's position into our content item's coordinate space
                var pos = item.mapToItem(contentItem, 0, 0)

                // Ensure some extra space is visible around the element we're scrolling to
                var scrollMargin = height > 100 ? VbTokens.px(64) : 0

                if (pos.y - scrollMargin < contentY) {
                    autoScrollAnimation.from = contentY
                    autoScrollAnimation.to = Math.max(pos.y - scrollMargin, 0)
                    autoScrollAnimation.start()
                }
                else if (pos.y + item.height + scrollMargin > contentY + height) {
                    autoScrollAnimation.from = contentY
                    autoScrollAnimation.to = Math.min(pos.y + item.height + scrollMargin - height, contentHeight - height)
                    autoScrollAnimation.start()
                }
            }
        }

    // Content text sits rowInset inside the panel so focused rows can bleed their fill to
    // the panel edges. The rail already names the screen and the category: no title here.
    Column {
        id: settingsColumn1
        width: settingsFlick.width
        padding: 0
        leftPadding: settingsPage.rowInset
        rightPadding: settingsPage.rowInset
        topPadding: settingsPage.contentTop
        spacing: VbTokens.px(56)

        DeckSettings {
            visible: settingsPage.category === 6 || settingsPage.category === 7
            tv: settingsPage.category === 7
            width: parent.width - parent.leftPadding - parent.rightPadding
            onBack: settingsPage.focusCategoryRow(settingsPage.category)
        }

        // ---- Live stream summary line (redesign), relocated here (was inside Basic
        // Settings) so it sits directly under the "Video" title like the design.
        // Numbers render in accent; the rest stays dim. Content/bindings unchanged.
        Text {
            id: streamSummaryLabel
            visible: settingsPage.category === 0
            width: parent.width - (parent.leftPadding + parent.rightPadding)
            textFormat: Text.RichText
            function codecName(v) {
                if (v === StreamingPreferences.VCC_FORCE_H264) return "H.264"
                if (v === StreamingPreferences.VCC_FORCE_HEVC ||
                    v === StreamingPreferences.VCC_FORCE_HEVC_HDR_DEPRECATED) return "HEVC"
                if (v === StreamingPreferences.VCC_FORCE_AV1) return "AV1"
                return qsTr("Auto codec")
            }
            text: "<font color=\"" + VbTokens.ink + "\"><b>" + StreamingPreferences.width + "×" + StreamingPreferences.height + "</b></font> · " +
                  "<font color=\"" + VbTokens.ink + "\"><b>" + StreamingPreferences.fps + " fps</b></font> · " +
                  "<font color=\"" + VbTokens.ink + "\"><b>" + (StreamingPreferences.bitrateKbps / 1000).toFixed(0) + " Mbps</b></font>" +
                  "<font color=\"" + VbTokens.ink2 + "\"> — " + codecName(StreamingPreferences.videoCodecConfig) +
                  (StreamingPreferences.enableHdr ? " · HDR" : "") + "</font>"
            font.family: VbTokens.fontText
            font.pixelSize: VbTokens.typeMeta
            color: VbTokens.ink2
            wrapMode: Text.Wrap
        }

        VbSettingsCard {
            id: vibepolloPresetsGroupBox
            visible: settingsPage.category === 0
            width: (parent.width - (parent.leftPadding + parent.rightPadding))

            // Re-sync the resolution and FPS combo selections to the current
            // preferences after a preset is applied (the bitrate slider is already
            // bound live). If the matching entry isn't in a combo's model yet, the
            // selection is left as-is — the stream still uses the preference values.
            function reconcileResolutionFps() {
                for (var i = 0; i < resolutionListModel.count; i++) {
                    var e = resolutionListModel.get(i)
                    if (!e.is_custom &&
                        parseInt(e.video_width) === StreamingPreferences.width &&
                        parseInt(e.video_height) === StreamingPreferences.height) {
                        resolutionComboBox.currentIndex = i
                        break
                    }
                }
                for (var j = 0; j < fpsListModel.count; j++) {
                    var f = fpsListModel.get(j)
                    if (!f.is_custom && parseInt(f.video_fps) === StreamingPreferences.fps) {
                        fpsComboBox.currentIndex = j
                        break
                    }
                }
            }

            function applyVibepolloPreset(presetIndex, presetName) {
                StreamingPreferences.applyPreset(presetIndex)
                reconcileResolutionFps()
                presetStatusLabel.text = qsTr("Applied: %1 — takes effect on the next stream.").arg(presetName)
            }

            Column {
                anchors.fill: parent
                spacing: VbTokens.space2

                VbSectionHeader {
                    // Generic wording — no host/device product names.
                    text: qsTr("Presets")
                }

                Label {
                    width: parent.width
                    text: qsTr("One-click starting points for common quality/performance trade-offs (HEVC, hardware decode). Pick one, then fine-tune anything below.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    color: VbTokens.ink2
                    wrapMode: Text.Wrap
                }

                Flow {
                    width: parent.width
                    spacing: VbTokens.space2

                    Button {
                        text: qsTr("Quality · 1200p120")
                        onClicked: vibepolloPresetsGroupBox.applyVibepolloPreset(0, qsTr("Quality"))
                    }
                    Button {
                        text: qsTr("Balanced · 1200p90")
                        onClicked: vibepolloPresetsGroupBox.applyVibepolloPreset(1, qsTr("Balanced"))
                    }
                    Button {
                        text: qsTr("Performance · 800p120")
                        onClicked: vibepolloPresetsGroupBox.applyVibepolloPreset(2, qsTr("Performance"))
                    }
                    Button {
                        text: qsTr("Battery · 800p60")
                        onClicked: vibepolloPresetsGroupBox.applyVibepolloPreset(3, qsTr("Battery Saver"))
                    }
                }

                Label {
                    id: presetStatusLabel
                    width: parent.width
                    text: ""
                    visible: text !== ""
                    color: VbTokens.ink
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                }
            }
        }

        VbSettingsCard {
            id: basicSettingsGroupBox
            visible: settingsPage.category === 0
            width: (parent.width - (parent.leftPadding + parent.rightPadding))

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                // Vibemis: recommend this device's native resolution so users pick the sharpest
                // option without guesswork.
                // NOTE: SystemProperties.maximumResolution is the *decoder* ceiling, which
                // is (0,0) on devices whose decoder can exceed 1080p (e.g. Legion Go S Z2), so it
                // can't be the native-resolution source on capable hardware. Prefer the actual panel
                // size from QML's Screen attached property; fall back to the decoder max only if
                // Screen is somehow unavailable. Hidden only if neither yields a positive size.
                Label {
                    width: parent.width
                    readonly property int nativeResW: Screen.width > 0 ? Screen.width
                                                       : SystemProperties.maximumResolution.width
                    readonly property int nativeResH: Screen.height > 0 ? Screen.height
                                                       : SystemProperties.maximumResolution.height
                    visible: nativeResW > 0 && nativeResH > 0
                    text: "💡 " + qsTr("This device's native resolution is %1×%2 — matching it gives the sharpest image (use a lower resolution only if you need more performance).")
                          .arg(nativeResW).arg(nativeResH)
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.ink2
                    bottomPadding: VbTokens.space1
                }

                // ---- Resolution / Frame rate cards (redesign) ----
                Row {
                    spacing: VbTokens.space5
                    width: parent.width

                    AutoResizingComboBox {
                        // Tile look (surface, inverse fill when focused) — visual only.
                        // Model/functions/dialog below are unchanged.
                        width: (parent.width - parent.spacing) / 2
                        padding: 0
                        // The content Column is inset by 24px margins that don't count
                        // toward the control's implicit height, so the value text used to render
                        // past the card's bottom edge. Size the card to content + both margins.
                        implicitHeight: resolutionCardContent.implicitHeight + 2 * VbTokens.space5
                        background: Rectangle {
                            color: resolutionComboBox.activeFocus ? VbTokens.focusBg : VbTokens.surface
                            radius: VbTokens.radiusRow
                            Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
                        }
                        indicator: Item { width: 0; height: 0 }
                        contentItem: Column {
                            id: resolutionCardContent
                            anchors.fill: parent
                            anchors.margins: VbTokens.space5
                            spacing: VbTokens.space3
                            Text {
                                width: parent.width
                                text: qsTr("Resolution")
                                font.family: VbTokens.fontText
                                font.pixelSize: VbTokens.typeMeta
                                color: resolutionComboBox.activeFocus ? VbTokens.focusInk : VbTokens.ink2
                                elide: Text.ElideRight
                            }
                            Row {
                                width: parent.width
                                spacing: VbTokens.px(12)
                                Text {
                                    width: parent.width - parent.spacing - VbTokens.px(28)
                                    text: resolutionComboBox.displayText
                                    font.family: VbTokens.fontText
                                    font.weight: Font.DemiBold
                                    font.pixelSize: VbTokens.typeRow
                                    color: resolutionComboBox.activeFocus ? VbTokens.focusInk : VbTokens.ink
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: "⌄"
                                    font.pixelSize: VbTokens.typeRow
                                    color: resolutionComboBox.activeFocus ? VbTokens.focusInk : VbTokens.ink2
                                }
                            }
                        }
                        // Unlike the auto-sizing combos elsewhere, this combo's width is
                        // fixed by the card, so long entries (e.g. "Native (Excluding Notch)
                        // (1920x1200)") could overflow the default popup delegate. Elide instead.
                        delegate: ItemDelegate {
                            width: resolutionComboBox.width
                            highlighted: resolutionComboBox.highlightedIndex === index
                            contentItem: Text {
                                text: model.text
                                font: resolutionComboBox.font
                                color: VbTokens.ink
                                elide: Text.ElideRight
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                        property int lastIndexValue

                        function addDetectedResolution(friendlyNamePrefix, rect) {
                            var indexToAdd = 0
                            for (var j = 0; j < resolutionComboBox.count; j++) {
                                var existing_width = parseInt(resolutionListModel.get(j).video_width);
                                var existing_height = parseInt(resolutionListModel.get(j).video_height);

                                if (rect.width === existing_width && rect.height === existing_height) {
                                    // Duplicate entry, skip
                                    indexToAdd = -1
                                    break
                                }
                                else if (rect.width * rect.height > existing_width * existing_height) {
                                    // Candidate entrypoint after this entry
                                    indexToAdd = j + 1
                                }
                            }

                            // Insert this display's resolution if it's not a duplicate
                            if (indexToAdd >= 0) {
                                resolutionListModel.insert(indexToAdd,
                                                           {
                                                               "text": friendlyNamePrefix+" ("+rect.width+"x"+rect.height+")",
                                                               "video_width": ""+rect.width,
                                                               "video_height": ""+rect.height,
                                                               "is_custom": false
                                                           })
                            }
                        }

                        // ignore setting the index at first, and actually set it when the component is loaded
                        Component.onCompleted: {
                            // Refresh display data before using it to build the list
                            SystemProperties.refreshDisplays()

                            // Add native and safe area resolutions for all attached displays
                            var done = false
                            for (var displayIndex = 0; !done; displayIndex++) {
                                var screenRect = SystemProperties.getNativeResolution(displayIndex);
                                var safeAreaRect = SystemProperties.getSafeAreaResolution(displayIndex);

                                if (screenRect.width === 0) {
                                    // Exceeded max count of displays
                                    done = true
                                    break
                                }

                                addDetectedResolution(qsTr("Native"), screenRect)
                                addDetectedResolution(qsTr("Native (Excluding Notch)"), safeAreaRect)
                            }

                            // Prune resolutions that are over the decoder's maximum
                            var max_pixels = SystemProperties.maximumResolution.width * SystemProperties.maximumResolution.height;
                            if (max_pixels > 0) {
                                for (var j = 0; j < resolutionComboBox.count; j++) {
                                    var existing_width = parseInt(resolutionListModel.get(j).video_width);
                                    var existing_height = parseInt(resolutionListModel.get(j).video_height);

                                    if (existing_width * existing_height > max_pixels) {
                                        resolutionListModel.remove(j)
                                        j--
                                    }
                                }
                            }

                            // load the saved width/height, and iterate through the ComboBox until a match is found
                            // and set it to that index.
                            var saved_width = StreamingPreferences.width
                            var saved_height = StreamingPreferences.height
                            var index_set = false
                            for (var i = 0; i < resolutionListModel.count; i++) {
                                var el_width = parseInt(resolutionListModel.get(i).video_width);
                                var el_height = parseInt(resolutionListModel.get(i).video_height);

                                if (saved_width === el_width && saved_height === el_height) {
                                    currentIndex = i
                                    index_set = true
                                    break
                                }
                            }

                            if (!index_set) {
                                // We did not find a match. This must be a custom resolution.
                                resolutionListModel.append({
                                                               "text": qsTr("Custom")+" ("+StreamingPreferences.width+"x"+StreamingPreferences.height+")",
                                                               "video_width": ""+StreamingPreferences.width,
                                                               "video_height": ""+StreamingPreferences.height,
                                                               "is_custom": true
                                                           })
                                currentIndex = resolutionListModel.count - 1
                            }
                            else {
                                resolutionListModel.append({
                                                               "text": qsTr("Custom"),
                                                               "video_width": "",
                                                               "video_height": "",
                                                               "is_custom": true
                                                           })
                            }

                            // Since we don't call activate() here, we need to trigger
                            // width calculation manually
                            recalculateWidth()

                            lastIndexValue = currentIndex
                        }

                        id: resolutionComboBox
                        maximumWidth: parent.width / 2
                        textRole: "text"
                        model: ListModel {
                            id: resolutionListModel
                            // Other elements may be added at runtime
                            // based on attached display resolution
                            ListElement {
                                text: qsTr("720p")
                                video_width: "1280"
                                video_height: "720"
                                is_custom: false
                            }
                            ListElement {
                                text: qsTr("1080p")
                                video_width: "1920"
                                video_height: "1080"
                                is_custom: false
                            }
                            ListElement {
                                text: qsTr("1440p")
                                video_width: "2560"
                                video_height: "1440"
                                is_custom: false
                            }
                            ListElement {
                                text: qsTr("4K")
                                video_width: "3840"
                                video_height: "2160"
                                is_custom: false
                            }
                        }

                        function updateBitrateForSelection() {
                            var selectedWidth = parseInt(resolutionListModel.get(currentIndex).video_width)
                            var selectedHeight = parseInt(resolutionListModel.get(currentIndex).video_height)

                            // Only modify the bitrate if the values actually changed
                            if (StreamingPreferences.width !== selectedWidth || StreamingPreferences.height !== selectedHeight) {
                                StreamingPreferences.width = selectedWidth
                                StreamingPreferences.height = selectedHeight

                                if (StreamingPreferences.autoAdjustBitrate) {
                                    StreamingPreferences.bitrateKbps = StreamingPreferences.getDefaultBitrate(StreamingPreferences.width,
                                                                                                              StreamingPreferences.height,
                                                                                                              StreamingPreferences.fps,
                                                                                                              StreamingPreferences.enableYUV444);
                                    slider.value = StreamingPreferences.bitrateKbps
                                }
                            }

                            lastIndexValue = currentIndex
                        }

                        // ::onActivated must be used, as it only listens for when the index is changed by a human
                        onActivated : {
                            if (resolutionListModel.get(currentIndex).is_custom) {
                                customResolutionDialog.open()
                            }
                            else {
                                updateBitrateForSelection()
                            }
                        }

                        NavigableDialog {
                            id: customResolutionDialog
                            standardButtons: Dialog.Ok | Dialog.Cancel
                            onOpened: {
                                // Force keyboard focus on the textbox so keyboard navigation works
                                widthField.forceActiveFocus()

                                // standardButton() was added in Qt 5.10, so we must check for it first
                                if (customResolutionDialog.standardButton) {
                                    customResolutionDialog.standardButton(Dialog.Ok).enabled = customResolutionDialog.isInputValid()
                                }
                            }

                            onClosed: {
                                widthField.clear()
                                heightField.clear()
                            }

                            onRejected: {
                                resolutionComboBox.currentIndex = resolutionComboBox.lastIndexValue
                            }

                            function isInputValid() {
                                // If we have text in either textbox that isn't valid,
                                // reject the input.
                                if ((!widthField.acceptableInput && widthField.text) ||
                                        (!heightField.acceptableInput && heightField.text)) {
                                    return false
                                }

                                // The textboxes need to have text or placeholder text
                                if ((!widthField.text && !widthField.placeholderText) ||
                                        (!heightField.text && !heightField.placeholderText)) {
                                    return false
                                }

                                return true
                            }

                            onAccepted: {
                                // Reject if there's invalid input
                                if (!isInputValid()) {
                                    reject()
                                    return
                                }

                                var width = widthField.text ? widthField.text : widthField.placeholderText
                                var height = heightField.text ? heightField.text : heightField.placeholderText

                                // Find and update the custom entry
                                for (var i = 0; i < resolutionListModel.count; i++) {
                                    if (resolutionListModel.get(i).is_custom) {
                                        resolutionListModel.setProperty(i, "video_width", width)
                                        resolutionListModel.setProperty(i, "video_height", height)
                                        resolutionListModel.setProperty(i, "text", "Custom ("+width+"x"+height+")")

                                        // Now update the bitrate using the custom resolution
                                        resolutionComboBox.currentIndex = i
                                        resolutionComboBox.updateBitrateForSelection()

                                        // Update the combobox width too
                                        resolutionComboBox.recalculateWidth()
                                        break
                                    }
                                }
                            }

                            ColumnLayout {
                                Label {
                                    text: qsTr("Custom resolutions are not officially supported by GeForce Experience, so it will not set your host display resolution. You will need to set it manually while in game.") + "\n\n" +
                                          qsTr("Resolutions that are not supported by your client or host PC may cause streaming errors.") + "\n"
                                    wrapMode: Label.WordWrap
                                    Layout.maximumWidth: 300
                                }

                                Label {
                                    text: qsTr("Enter a custom resolution:")
                                    font.bold: true
                                }

                                RowLayout {
                                    TextField {
                                        id: widthField
                                        maximumLength: 5
                                        inputMethodHints: Qt.ImhDigitsOnly
                                        placeholderText: resolutionListModel.get(resolutionComboBox.currentIndex).video_width
                                        validator: IntValidator{bottom:256; top:8192}
                                        focus: true

                                        onTextChanged: {
                                            // standardButton() was added in Qt 5.10, so we must check for it first
                                            if (customResolutionDialog.standardButton) {
                                                customResolutionDialog.standardButton(Dialog.Ok).enabled = customResolutionDialog.isInputValid()
                                            }
                                        }

                                        Keys.onReturnPressed: {
                                            customResolutionDialog.accept()
                                        }

                                        Keys.onEnterPressed: {
                                            customResolutionDialog.accept()
                                        }
                                    }

                                    Label {
                                        text: "x"
                                        font.bold: true
                                    }

                                    TextField {
                                        id: heightField
                                        maximumLength: 5
                                        inputMethodHints: Qt.ImhDigitsOnly
                                        placeholderText: resolutionListModel.get(resolutionComboBox.currentIndex).video_height
                                        validator: IntValidator{bottom:256; top:8192}

                                        onTextChanged: {
                                            // standardButton() was added in Qt 5.10, so we must check for it first
                                            if (customResolutionDialog.standardButton) {
                                                customResolutionDialog.standardButton(Dialog.Ok).enabled = customResolutionDialog.isInputValid()
                                            }
                                        }

                                        Keys.onReturnPressed: {
                                            customResolutionDialog.accept()
                                        }

                                        Keys.onEnterPressed: {
                                            customResolutionDialog.accept()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    AutoResizingComboBox {
                        // Redesign: card look, matching the Resolution card. Visual only.
                        width: (parent.width - parent.spacing) / 2
                        padding: 0
                        // Same content-margin sizing fix as the Resolution card — keeps
                        // the frame-rate value text inside the card bounds.
                        implicitHeight: fpsCardContent.implicitHeight + 2 * VbTokens.space5
                        background: Rectangle {
                            color: fpsComboBox.activeFocus ? VbTokens.focusBg : VbTokens.surface
                            radius: VbTokens.radiusRow
                            Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
                        }
                        indicator: Item { width: 0; height: 0 }
                        contentItem: Column {
                            id: fpsCardContent
                            anchors.fill: parent
                            anchors.margins: VbTokens.space5
                            spacing: VbTokens.space3
                            Text {
                                width: parent.width
                                text: qsTr("Frame rate")
                                font.family: VbTokens.fontText
                                font.pixelSize: VbTokens.typeMeta
                                color: fpsComboBox.activeFocus ? VbTokens.focusInk : VbTokens.ink2
                                elide: Text.ElideRight
                            }
                            Row {
                                width: parent.width
                                spacing: VbTokens.px(12)
                                Text {
                                    width: parent.width - parent.spacing - VbTokens.px(28)
                                    text: fpsComboBox.displayText
                                    font.family: VbTokens.fontText
                                    font.weight: Font.DemiBold
                                    font.pixelSize: VbTokens.typeRow
                                    color: fpsComboBox.activeFocus ? VbTokens.focusInk : VbTokens.ink
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: "⌄"
                                    font.pixelSize: VbTokens.typeRow
                                    color: fpsComboBox.activeFocus ? VbTokens.focusInk : VbTokens.ink2
                                }
                            }
                        }
                        // Fixed-width card combo — elide long popup entries (e.g.
                        // "Custom (119.88 Hz)") instead of letting them overflow the delegate.
                        delegate: ItemDelegate {
                            width: fpsComboBox.width
                            highlighted: fpsComboBox.highlightedIndex === index
                            contentItem: Text {
                                text: model.text
                                font: fpsComboBox.font
                                color: VbTokens.ink
                                elide: Text.ElideRight
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                        property int lastIndexValue

                        function updateBitrateForSelection() {
                            // Only modify the bitrate if the values actually changed
                            var selectedItem = model.get(fpsComboBox.currentIndex)
                            var selectedFps = parseInt(selectedItem.video_fps)
                            if (StreamingPreferences.fps !== selectedFps) {
                                StreamingPreferences.fps = selectedFps

                                if (StreamingPreferences.autoAdjustBitrate) {
                                    var newDefault = StreamingPreferences.getDefaultBitrate(StreamingPreferences.width,
                                                                                            StreamingPreferences.height,
                                                                                            StreamingPreferences.fps,
                                                                                            StreamingPreferences.enableYUV444);
                                    // BL-2265: a VRR-derived rate (e.g. 116 FPS on a 120 Hz
                                    // panel) changes fps, not bandwidth appetite. Auto-adjust
                                    // may LOWER the bitrate for these choices but must never
                                    // raise it past the user's last-known value — inflating
                                    // the default estimate for a derived fps is what pushed
                                    // a ~25 Mbps stream onto a ~12 Mbps path in the RCA.
                                    var isVrrDerived = selectedItem.kind === "vrr" ||
                                                       selectedItem.kind === "low-latency-vrr"
                                    if (isVrrDerived && newDefault > StreamingPreferences.bitrateKbps) {
                                        console.info("BL-2265: VRR-derived " + selectedFps +
                                                     " FPS keeps bitrate at " + StreamingPreferences.bitrateKbps +
                                                     " kbps (default estimate " + newDefault + " kbps not applied)")
                                    }
                                    else {
                                        StreamingPreferences.bitrateKbps = newDefault
                                        slider.value = StreamingPreferences.bitrateKbps
                                    }
                                }
                            }

                            lastIndexValue = currentIndex
                        }

                        NavigableDialog {
                            property bool isRefreshRateMode: false
                            
                            function isInputValid() {
                                // If we have text that isn't valid, reject the input.
                                if (!fpsField.acceptableInput && fpsField.text) {
                                    return false
                                }

                                // Allow empty field (will use placeholder text) or valid input
                                return true
                            }

                            id: customFpsDialog
                            title: qsTr("Custom Display Refresh Rate")
                            standardButtons: Dialog.Ok | Dialog.Cancel
                            onOpened: {
                                // Force keyboard focus on the textbox so keyboard navigation works
                                fpsField.forceActiveFocus()

                                // Check if we have a saved custom refresh rate value
                                if (StreamingPreferences.enableFractionalRefreshRate && StreamingPreferences.customRefreshRate > 0) {
                                    fpsField.text = StreamingPreferences.customRefreshRate.toString()
                                    customFpsDialog.isRefreshRateMode = true
                                } else {
                                    fpsField.text = ""
                                    customFpsDialog.isRefreshRateMode = false
                                }

                                // standardButton() was added in Qt 5.10, so we must check for it first
                                if (customFpsDialog.standardButton) {
                                    customFpsDialog.standardButton(Dialog.Ok).enabled = customFpsDialog.isInputValid()
                                }
                            }

                            onClosed: {
                                fpsField.clear()
                            }

                            onRejected: {
                                fpsComboBox.currentIndex = fpsComboBox.lastIndexValue
                            }

                            onAccepted: {
                                // Reject if there's invalid input
                                if (!isInputValid()) {
                                    reject()
                                    return
                                }

                                // Check if user entered a value
                                var enteredValue = fpsField.text ? fpsField.text : fpsField.placeholderText
                                var hasCustomValue = fpsField.text && fpsField.text.trim() !== ""
                                
                                if (hasCustomValue) {
                                    // User entered a custom refresh rate - enable fractional refresh rate mode
                                    var refreshRate = parseFloat(enteredValue)
                                    if (!isNaN(refreshRate)) {
                                        StreamingPreferences.customRefreshRate = refreshRate
                                        StreamingPreferences.enableFractionalRefreshRate = true
                                        StreamingPreferences.fps = Math.round(refreshRate)
                                        
                                        // Update the FPS dropdown to reflect the new value
                                        for (var i = 0; i < fpsListModel.count; i++) {
                                            if (fpsListModel.get(i).is_custom) {
                                                fpsListModel.setProperty(i, "video_fps", Math.round(refreshRate).toString())
                                                fpsListModel.setProperty(i, "text", qsTr("Custom (%1 Hz)").arg(refreshRate.toFixed(2)))
                                                fpsComboBox.currentIndex = i
                                                fpsComboBox.updateBitrateForSelection()
                                                fpsComboBox.recalculateWidth()
                                                break
                                            }
                                        }
                                    }
                                } else {
                                    // User didn't enter a value - disable fractional refresh rate mode
                                    StreamingPreferences.enableFractionalRefreshRate = false
                                    
                                    // Use default/standard FPS value 
                                    var fps = parseInt(fpsField.placeholderText)
                                    if (isNaN(fps)) fps = 60 // fallback to 60 FPS
                                    
                                    StreamingPreferences.fps = fps

                                    // Find and update the custom entry
                                    for (var i = 0; i < fpsListModel.count; i++) {
                                        if (fpsListModel.get(i).is_custom) {
                                            fpsListModel.setProperty(i, "video_fps", fps.toString())
                                            fpsListModel.setProperty(i, "text", qsTr("Custom (%1 FPS)").arg(fps))

                                            // Now update the bitrate using the custom resolution
                                            fpsComboBox.currentIndex = i
                                            fpsComboBox.updateBitrateForSelection()

                                            // Update the combobox width too
                                            fpsComboBox.recalculateWidth()
                                            break
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                width: Math.max(300, customFpsDialog.availableWidth)
                                spacing: VbTokens.space3

                                Label {
                                    text: qsTr("Enter a custom display refresh rate (Hz):")
                                    font.bold: true
                                }

                                RowLayout {
                                        TextField {
                                            id: fpsField
                                            maximumLength: 6
                                            inputMethodHints: Qt.ImhFormattedNumbersOnly
                                            placeholderText: "144.0"
                                            validator: refreshRateValidator
                                            focus: true

                                            IntValidator {
                                                id: intValidator
                                                bottom: 10
                                                top: 500
                                            }
                                            
                                            DoubleValidator {
                                                id: refreshRateValidator
                                                bottom: 10.0
                                                top: 500.0
                                                decimals: 2
                                            }

                                        onTextChanged: {
                                            // Automatically enable fractional refresh rate if there's a value
                                            var hasValue = fpsField.text && fpsField.text.trim() !== ""
                                            customFpsDialog.isRefreshRateMode = hasValue
                                            StreamingPreferences.enableFractionalRefreshRate = hasValue
                                            
                                            // standardButton() was added in Qt 5.10, so we must check for it first
                                            if (customFpsDialog.standardButton) {
                                                customFpsDialog.standardButton(Dialog.Ok).enabled = customFpsDialog.isInputValid()
                                            }
                                        }

                                        Keys.onReturnPressed: {
                                            customFpsDialog.accept()
                                        }

                                        Keys.onEnterPressed: {
                                            customFpsDialog.accept()
                                        }
                                    }
                                }
                            }
                        }

                        // Vibemis (BL-2212): the FPS list is built by
                        // VrrRatePolicy::buildChoices via
                        // StreamingPreferences.getFpsChoices — with VRR enabled,
                        // exact native refresh choices are replaced by the
                        // calculated VRR and low-latency VRR rates for each
                        // detected display (e.g. 116 FPS on a 120 Hz panel).
                        function getRefreshRates() {
                            var refreshRates = []
                            for (var displayIndex = 0; ; displayIndex++) {
                                var refreshRate = SystemProperties.getRefreshRate(displayIndex)
                                if (refreshRate === 0) {
                                    break
                                }

                                refreshRates.push(refreshRate)
                            }

                            return refreshRates
                        }

                        function choiceText(choice) {
                            switch (choice.kind) {
                            case "vrr":
                                return qsTr("VRR (%1 FPS)").arg(choice.video_fps)
                            case "low-latency-vrr":
                                return qsTr("Low-latency VRR (%1 FPS)").arg(choice.video_fps)
                            case "custom":
                                return qsTr("Custom (%1 FPS)").arg(choice.video_fps)
                            default:
                                return qsTr("%1 FPS").arg(choice.video_fps)
                            }
                        }

                        function reinitialize() {
                            var choices = StreamingPreferences.getFpsChoices(getRefreshRates())
                            model.clear()
                            var hasCustomChoice = false

                            for (var i = 0; i < choices.length; i++) {
                                var choice = choices[i]
                                hasCustomChoice = hasCustomChoice || choice.is_custom
                                model.append({
                                                 "text": choiceText(choice),
                                                 "video_fps": choice.video_fps,
                                                 "is_custom": choice.is_custom,
                                                 // BL-2265: carried so updateBitrateForSelection
                                                 // can tell VRR-derived rates from user rates.
                                                 "kind": choice.kind
                                             })
                            }

                            var saved_fps = StreamingPreferences.fps
                            var found = false
                            for (var i = 0; i < model.count; i++) {
                                var el_fps = parseInt(model.get(i).video_fps);

                                // Look for a matching frame rate
                                if (saved_fps === el_fps) {
                                    currentIndex = i
                                    found = true
                                    break
                                }
                            }

                            // VrrRatePolicy preserves every saved custom value.  An
                            // exact native refresh is intentionally absent in VRR
                            // mode (e.g. a saved 120 FPS on a 120 Hz panel), so
                            // default to the calculated VRR rate of the display
                            // instead — the recommended VRR streaming rate
                            // (BL-2212). Without VRR, fall back to the first
                            // valid choice for a stale external setting.
                            if (!found) {
                                currentIndex = model.count > 0 ? 0 : -1
                                for (var k = 0; k < model.count; k++) {
                                    if (choices[k] !== undefined && choices[k].kind === "vrr") {
                                        // Highest VRR-kind rate (the active
                                        // display's on single-panel handhelds)
                                        currentIndex = k
                                    }
                                }
                                if (currentIndex >= 0 && model.get(currentIndex).video_fps !== "") {
                                    var newFps = parseInt(model.get(currentIndex).video_fps)
                                    if (!isNaN(newFps) && StreamingPreferences.fps !== newFps) {
                                        StreamingPreferences.fps = newFps
                                    }
                                }
                            }

                            if (!hasCustomChoice) {
                                model.append({
                                                 "text": qsTr("Custom"),
                                                 "video_fps": "",
                                                 "is_custom": true,
                                                 "kind": "custom"
                                             })
                            }

                            recalculateWidth()

                            lastIndexValue = currentIndex
                        }

                        // ignore setting the index at first, and actually set it when the component is loaded
                        Component.onCompleted: {
                            reinitialize()
                            languageChanged.connect(reinitialize)
                            StreamingPreferences.enableVsyncChanged.connect(reinitialize)
                            StreamingPreferences.enableVrrChanged.connect(reinitialize)
                        }

                        model: ListModel {
                            id: fpsListModel
                            // Elements are populated at runtime by reinitialize()
                        }

                        id: fpsComboBox
                        maximumWidth: parent.width / 2
                        textRole: "text"
                        // ::onActivated must be used, as it only listens for when the index is changed by a human
                        onActivated : {
                            if (model.get(currentIndex).is_custom) {
                                customFpsDialog.open()
                            }
                            else {
                                updateBitrateForSelection()
                            }
                        }
                    }
                }

                // ---- Video bitrate card (redesign) ----
                Rectangle {
                    width: parent.width
                    height: bitrateCardColumn.implicitHeight + 2 * VbTokens.space5
                    radius: VbTokens.radiusRow
                    color: VbTokens.surface

                    Column {
                        id: bitrateCardColumn
                        anchors.fill: parent
                        anchors.margins: VbTokens.space5
                        spacing: VbTokens.space4

                        Item {
                            width: parent.width
                            height: Math.max(bitrateTitle.implicitHeight, bitrateValueText.implicitHeight)

                            Text {
                                id: bitrateTitle
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Video bitrate")
                                font.family: VbTokens.fontText
                                font.weight: Font.Medium
                                font.pixelSize: VbTokens.typeRow
                                color: VbTokens.ink
                            }
                            Text {
                                id: bitrateValueText
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("%1 Mbps").arg((StreamingPreferences.bitrateKbps / 1000).toFixed(0))
                                font.family: VbTokens.fontMono
                                font.weight: Font.Medium
                                font.pixelSize: VbTokens.typeRow
                                color: VbTokens.ink
                            }
                        }

                        Row {
                            width: parent.width
                            spacing: VbTokens.space3

                            Slider {
                                id: slider
                                // Read by the hint bar ("Change" with the d-pad).
                                property bool vbChangeable: true
                                implicitHeight: VbTokens.px(48)

                                value: StreamingPreferences.bitrateKbps

                                stepSize: 500
                                from : 500
                                to: StreamingPreferences.unlockBitrate ? 500000 : 150000

                                snapMode: "SnapOnRelease"
                                width: parent.width - (resetBitrateButton.visible ? resetBitrateButton.width + parent.spacing : 0)

                                background: Rectangle {
                                    x: slider.leftPadding
                                    y: slider.topPadding + slider.availableHeight / 2 - height / 2
                                    width: slider.availableWidth
                                    height: VbTokens.px(10)
                                    radius: height / 2
                                    color: VbTokens.surface2
                                    Rectangle {
                                        width: slider.visualPosition * parent.width
                                        height: parent.height
                                        radius: height / 2
                                        color: VbTokens.ink
                                    }
                                }
                                handle: Rectangle {
                                    x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
                                    y: slider.topPadding + slider.availableHeight / 2 - height / 2
                                    // Focused: a bigger handle (the slider has no row fill of its own).
                                    width: slider.activeFocus ? VbTokens.px(40) : VbTokens.px(28)
                                    height: width
                                    radius: width / 2
                                    color: VbTokens.ink
                                    Behavior on width { NumberAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
                                }

                                onValueChanged: {
                                    StreamingPreferences.bitrateKbps = value
                                }

                                onMoved: {
                                    StreamingPreferences.autoAdjustBitrate = false
                                }
                            }

                            Button {
                                id: resetBitrateButton
                                font.capitalization: Font.MixedCase   // Vibemis: no ALL-CAPS "USE DEFAULT (30 MBPS)"
                                text: qsTr("Use Default (%1 Mbps)").arg(StreamingPreferences.getDefaultBitrate(StreamingPreferences.width, StreamingPreferences.height, StreamingPreferences.fps, StreamingPreferences.enableYUV444) / 1000.0)
                                visible: StreamingPreferences.bitrateKbps !== StreamingPreferences.getDefaultBitrate(StreamingPreferences.width, StreamingPreferences.height, StreamingPreferences.fps, StreamingPreferences.enableYUV444)
                                onClicked: {
                                    var defaultBitrate = StreamingPreferences.getDefaultBitrate(StreamingPreferences.width, StreamingPreferences.height, StreamingPreferences.fps, StreamingPreferences.enableYUV444)
                                    StreamingPreferences.bitrateKbps = defaultBitrate
                                    StreamingPreferences.autoAdjustBitrate = true
                                    slider.value = defaultBitrate
                                }
                            }
                        }

                        // Vibemis: rough data-usage estimate for the chosen bitrate. Helps users on
                        // metered connections or marginal Wi-Fi gauge cost/feasibility. Video only
                        // (audio/overhead excluded). GB/hour = kbps * 3600 / 8 / 1e6 = kbps * 0.00045.
                        // This is the design's "≈ N GB/hour..." card description line.
                        Text {
                            width: parent.width
                            text: "≈ " + qsTr("%1 GB/hour at this bitrate (video only). Lower on slower connections.")
                                  .arg((StreamingPreferences.bitrateKbps * 0.00045).toFixed(1))
                            font.family: VbTokens.fontText
                            font.pixelSize: VbTokens.typeHelp
                            wrapMode: Text.Wrap
                            color: VbTokens.ink2
                        }
                    }
                }

                // Vibemis: adaptive bitrate. BL-2265: default ON — gates the catastrophic
                // bitrate-collapse rescue (auto reconnect at a halved bitrate when the network
                // path can't sustain the configured rate) plus the CONN_STATUS_POOR log
                // recommendation. Live in-stream stepping remains pending protocol support
                // (see the adaptive-bitrate NOTE in session.cpp). Redesign toggle-row visual.
                VbToggleRow {
                    id: adaptiveBitrateCheck
                    text: qsTr("Adaptive bitrate")
                    checked: StreamingPreferences.adaptiveBitrate
                    onCheckedChanged: {
                        StreamingPreferences.adaptiveBitrate = checked
                    }


                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("When the network can't sustain the configured bitrate and the stream collapses, Couchmis automatically reconnects at a lower bitrate until the stream is usable. Your saved bitrate setting is never changed.")
                }

                // Vibemis (perf guidance): advise when the bitrate is set well above the recommended
                // default for the chosen resolution/fps. Very high bitrate over Wi-Fi (common on a
                // handheld) is the usual cause of stutter/dropped frames. Threshold = 2x recommended.
                Label {
                    width: parent.width
                    visible: StreamingPreferences.bitrateKbps >
                             StreamingPreferences.getDefaultBitrate(StreamingPreferences.width, StreamingPreferences.height, StreamingPreferences.fps, StreamingPreferences.enableYUV444) * 2
                    text: "⚠ " + qsTr("This bitrate is much higher than recommended for the selected resolution. On Wi-Fi this often causes stutter or dropped frames — lower it if the stream isn't smooth.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.warning
                    topPadding: VbTokens.space1
                }

                // BL-2263 (Settings IA): relocated from the (old) UI Settings card -
                // it modulates the stream bitrate configured just above.
                VbToggleRow {
                    id: reduceBitrateOnBatteryCheck
                    text: qsTr("Reduce bitrate when on battery")
                    checked: StreamingPreferences.reduceBitrateOnBattery
                    onCheckedChanged: {
                        StreamingPreferences.reduceBitrateOnBattery = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("When this device is running on battery, start streams at a lower bitrate (60% of the configured value) to save power and reduce heat. Plugged-in streams are unaffected.")
                }

                Label {
                    width: parent.width
                    id: windowModeTitle
                    text: qsTr("Display mode")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    visible: SystemProperties.hasDesktopEnvironment
                }

                AutoResizingComboBox {
                    function createModel() {
                        var model = Qt.createQmlObject('import QtQuick 2.0; ListModel {}', parent, '')

                        model.append({
                                         text: qsTr("Fullscreen"),
                                         val: StreamingPreferences.WM_FULLSCREEN
                                     })

                        model.append({
                                         text: qsTr("Borderless windowed"),
                                         val: StreamingPreferences.WM_FULLSCREEN_DESKTOP
                                     })

                        model.append({
                                         text: qsTr("Windowed"),
                                         val: StreamingPreferences.WM_WINDOWED
                                     })


                        // Set the recommended option based on the OS
                        for (var i = 0; i < model.count; i++) {
                            var thisWm = model.get(i).val;
                            if (thisWm === StreamingPreferences.recommendedFullScreenMode) {
                                model.get(i).text += " " + qsTr("(Recommended)")
                                model.move(i, 0, 1)
                                break
                            }
                        }

                        return model
                    }


                    // This is used on initialization and upon retranslation
                    function reinitialize() {
                        if (!visible) {
                            // Do nothing if the control won't even be visible
                            return
                        }

                        model = createModel()
                        currentIndex = 0

                        // VRR sessions use borderless presentation, but the
                        // saved window-mode preference is never overwritten
                        // (BL-2296, Nonary vrrForced parity): show what the
                        // session will actually use, restore on VRR-off.
                        var savedWm = vrrForced ?
                                          StreamingPreferences.WM_FULLSCREEN_DESKTOP :
                                          StreamingPreferences.windowMode
                        for (var i = 0; i < model.count; i++) {
                             var thisWm = model.get(i).val;
                             if (savedWm === thisWm) {
                                 currentIndex = i
                                 break
                             }
                        }

                        if (!vrrForced) {
                            activated(currentIndex)
                        }
                    }

                    Component.onCompleted: {
                        reinitialize()
                        languageChanged.connect(reinitialize)
                    }

                    id: windowModeComboBox
                    // Active VRR forces borderless presentation at stream
                    // start (session.cpp), so lock the combo while VRR is on
                    // instead of showing a choice that would be silently
                    // overridden (BL-2296, Nonary vrrForced parity).
                    property bool vrrForced: StreamingPreferences.enableVsync && StreamingPreferences.enableVrr
                    onVrrForcedChanged: reinitialize()
                    visible: SystemProperties.hasDesktopEnvironment
                    enabled: !SystemProperties.rendererAlwaysFullScreen && !vrrForced
                    hoverEnabled: true
                    textRole: "text"
                    onActivated: {
                        StreamingPreferences.windowMode = model.get(currentIndex).val
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: vrrForced ?
                                      qsTr("Borderless windowed mode is required for active VRR streaming. Your saved display mode will be restored for non-VRR sessions.")
                                    :
                                      qsTr("Fullscreen generally provides the best performance, but borderless windowed may work better with features like macOS Spaces, Alt+Tab, screenshot tools, on-screen overlays, etc.")
                }

                Label {
                    width: parent.width
                    // Disabled controls do not receive hover, so the vrrForced
                    // tooltip alone can never surface its explanation; show it
                    // as a caption while the lockout is active (BL-2296).
                    visible: windowModeComboBox.visible && windowModeComboBox.vrrForced
                    text: qsTr("Borderless windowed mode is required for active VRR streaming. Your saved display mode will be restored for non-VRR sessions.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    color: VbTokens.ink2
                    wrapMode: Text.Wrap
                }

                Label {
                    width: parent.width
                    id: videoScaleModeTitle
                    text: qsTr("Video scaling")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                }

                AutoResizingComboBox {
                    id: videoScaleModeComboBox
                    textRole: "text"
                    hoverEnabled: true
                    model: ListModel {
                        id: videoScaleModeModel
                        ListElement { text: qsTr("Fit (preserve aspect, letterbox)"); val: 0 }
                        ListElement { text: qsTr("Fill (crop to fill screen)"); val: 1 }
                        ListElement { text: qsTr("Stretch (fill, ignore aspect)"); val: 2 }
                    }

                    function reinitialize() {
                        var saved = StreamingPreferences.videoScaleMode
                        currentIndex = 0
                        for (var i = 0; i < videoScaleModeModel.count; i++) {
                            if (videoScaleModeModel.get(i).val === saved) {
                                currentIndex = i
                                break
                            }
                        }
                    }

                    Component.onCompleted: {
                        reinitialize()
                        languageChanged.connect(reinitialize)
                    }

                    onActivated: {
                        StreamingPreferences.videoScaleMode = videoScaleModeModel.get(currentIndex).val
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Fit shows the whole image with black bars if needed. Fill crops the image to fill the screen with no bars. Stretch fills the screen ignoring the aspect ratio.")
                }

                // Redesign toggle-row (title + sublabel + pill switch). Matches the design's
                // "V-Sync" row text exactly; the fuller explanation moves to the tooltip.
                VbToggleRow {
                    id: vsyncCheck
                    text: qsTr("V-Sync")
                    description: qsTr("Reduces tearing; may add latency")
                    checked: StreamingPreferences.enableVsync
                    onCheckedChanged: {
                        StreamingPreferences.enableVsync = checked
                    }


                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Disabling V-Sync allows sub-frame rendering latency, but it can display visible tearing")
                }

                // Redesign toggle-row. Extra setting beyond the mock — same visual
                // language as V-Sync above for consistency.
                //
                // BL-2529: this row sits between V-Sync and Enable VRR on purpose —
                // the same order Nonary shows, and the order the three settings
                // depend on each other in. BL-2704: with Enable VRR on this switch
                // has no effect — a VRR session always runs the pacing worker
                // (00d01555), and a rejected one falls back to paced fixed V-sync —
                // so the sublabel says so instead of offering a knob that does nothing.
                VbToggleRow {
                    id: framePacingCheck
                    text: qsTr("Frame pacing")
                    description: StreamingPreferences.enableVrr
                                 ? qsTr("No effect while Enable VRR is on: VRR always paces frames itself")
                                 : qsTr("Reduces micro-stutter by delaying early frames")
                    enabled: StreamingPreferences.enableVsync
                    // BL-2529: bind to the preference alone. The old
                    // "enableVsync && framePacing" binding meant turning V-Sync off
                    // drove `checked` to false, and onCheckedChanged then wrote that
                    // false back — silently destroying a stored "on" that the user
                    // never touched. `enabled` above already conveys that the row is
                    // inactive without V-Sync.
                    checked: StreamingPreferences.framePacing
                    onCheckedChanged: {
                        if (checked !== StreamingPreferences.framePacing) {
                            StreamingPreferences.framePacing = checked
                        }
                    }

                    // The first user click assigns `checked` imperatively, which
                    // destroys the declarative binding above — after that the row
                    // would ignore the low-latency preset and the display presets,
                    // both of which write framePacing directly. Re-sync from the
                    // NOTIFY signal so the switch never disagrees with the value the
                    // stream will actually use.
                    Connections {
                        target: StreamingPreferences
                        function onFramePacingChanged() {
                            framePacingCheck.checked = StreamingPreferences.framePacing
                        }
                    }


                    ToolTip.delay: 1000
                    ToolTip.timeout: 8000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Holds each frame back until its display slot instead of showing it as soon as it decodes. Smooths micro-stutter at the cost of a little latency. Applies to fixed V-Sync streaming. With Enable VRR on it has no effect: VRR always paces frames itself, and if VRR can't run the stream falls back to paced V-Sync.")
                }

                // Vibemis (BL-2212): VRR pacing toggle (vendored from Nonary
                // v6.1.0-vrr9.1). Same toggle-row visual language as V-Sync /
                // Frame pacing above. Enabling VRR auto-enables V-Sync (its
                // precondition) rather than graying itself out.
                VbToggleRow {
                    id: vrrCheck
                    text: qsTr("Enable VRR (beta)")
                    description: qsTr("Adaptive-sync presentation; turns on V-Sync automatically")
                    checked: StreamingPreferences.enableVrr
                    onCheckedChanged: {
                        if (checked !== StreamingPreferences.enableVrr) {
                            StreamingPreferences.enableVrr = checked
                        }
                        if (checked && !StreamingPreferences.enableVsync) {
                            // V-Sync is VRR's precondition: enable it automatically
                            // instead of failing silently at stream start.
                            StreamingPreferences.enableVsync = true
                        }
                    }


                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("VRR presents each frame as soon as the display can accept it on adaptive-sync displays. Requires V-Sync (enabled automatically). The Frame pacing switch above decides whether VRR also holds frames back to a learned margin; leaving it off is the default. Sessions without enough refresh-rate headroom fall back to fixed V-Sync pacing, and borderless fullscreen is used while VRR is active. If you see ghosting or double-images on fast motion, check the HOST first: frame generation (e.g. Lossless Scaling) on the host bakes interpolation artifacts and duplicated frames into the stream that no client setting can remove.")
                }

                // Vibemis: one-tap low-latency / "competitive" preset. Frame pacing delays
                // early frames (smoother but higher latency) and V-Sync adds a frame of latency;
                // turning both off minimises input-to-photon latency for fast/competitive games.
                Button {
                    id: lowLatencyPresetButton
                    text: qsTr("Apply low-latency preset")
                    onClicked: {
                        StreamingPreferences.framePacing = false
                        StreamingPreferences.enableVsync = false
                        // VRR requires V-Sync (BL-2212): the low-latency preset
                        // disables it, so turn VRR off too rather than leaving a
                        // request that would silently fall back at stream start.
                        StreamingPreferences.enableVrr = false
                        lowLatencyPresetButton.text = qsTr("Applied — V-Sync & frame pacing off")
                        lowLatencyFeedbackTimer.restart()
                    }
                    Timer {
                        id: lowLatencyFeedbackTimer
                        interval: 2000
                        onTriggered: lowLatencyPresetButton.text = qsTr("Apply low-latency preset")
                    }
                    ToolTip.delay: 1000
                    ToolTip.timeout: 6000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Turns off V-Sync and frame pacing for the lowest input latency (best for fast/competitive games). May introduce slight tearing.")
                }
            }
        }

        // BL-2263 (Settings IA): decoder/codec/renderer/HDR/YUV444 relocated here from
        // the Advanced page - they are Video concerns. Ids, bindings, tooltips and
        // preference keys unchanged; pure relocation.
        VbSettingsCard {
            id: videoDecodingGroupBox
            visible: settingsPage.category === 0
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Decoding & HDR")
                }

                Label {
                    width: parent.width
                    id: resVDSTitle
                    text: qsTr("Video decoder")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                }


                AutoResizingComboBox {
                    // ignore setting the index at first, and actually set it when the component is loaded
                    Component.onCompleted: {
                        var saved_vds = StreamingPreferences.videoDecoderSelection
                        currentIndex = 0
                        for (var i = 0; i < decoderListModel.count; i++) {
                            var el_vds = decoderListModel.get(i).val;
                            if (saved_vds === el_vds) {
                                currentIndex = i
                                break
                            }
                        }
                        activated(currentIndex)
                    }

                    id: decoderComboBox
                    textRole: "text"
                    model: ListModel {
                        id: decoderListModel
                        ListElement {
                            text: qsTr("Automatic (Recommended)")
                            val: StreamingPreferences.VDS_AUTO
                        }
                        ListElement {
                            text: qsTr("Force software decoding")
                            val: StreamingPreferences.VDS_FORCE_SOFTWARE
                        }
                        ListElement {
                            text: qsTr("Force hardware decoding")
                            val: StreamingPreferences.VDS_FORCE_HARDWARE
                        }
                    }
                    // ::onActivated must be used, as it only listens for when the index is changed by a human
                    onActivated: {
                        if (enabled) {
                            StreamingPreferences.videoDecoderSelection = decoderListModel.get(currentIndex).val
                        }
                    }
                }

                // Vibemis (perf guidance): warn when software decoding is forced. On the Legion Go S
                // Z2 (and most handhelds) hardware decoding cuts decode latency from ~8ms to ~2ms, so
                // forcing software decode noticeably hurts responsiveness. Shown only when relevant.
                Label {
                    width: parent.width
                    visible: StreamingPreferences.videoDecoderSelection === StreamingPreferences.VDS_FORCE_SOFTWARE
                    text: "⚠ " + qsTr("Software decoding adds latency (≈8 ms vs ≈2 ms for hardware) and raises CPU/battery use. Prefer \"Automatic\" unless hardware decoding is broken on this device.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.warning
                    topPadding: VbTokens.space1
                }

                Label {
                    width: parent.width
                    id: resVCCTitle
                    text: qsTr("Video codec")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                }

                AutoResizingComboBox {
                    // ignore setting the index at first, and actually set it when the component is loaded
                    Component.onCompleted: {
                        var saved_vcc = StreamingPreferences.videoCodecConfig

                        // Default to Automatic (relevant if HDR is enabled,
                        // where we will match none of the codecs in the list)
                        currentIndex = 0

                        for(var i = 0; i < codecListModel.count; i++) {
                            var el_vcc = codecListModel.get(i).val;
                            if (saved_vcc === el_vcc) {
                                currentIndex = i
                                break
                            }
                        }

                        activated(currentIndex)
                    }

                    id: codecComboBox
                    textRole: "text"
                    model: ListModel {
                        id: codecListModel
                        ListElement {
                            text: qsTr("Automatic (Recommended)")
                            val: StreamingPreferences.VCC_AUTO
                        }
                        ListElement {
                            text: qsTr("H.264")
                            val: StreamingPreferences.VCC_FORCE_H264
                        }
                        ListElement {
                            text: qsTr("HEVC (H.265)")
                            val: StreamingPreferences.VCC_FORCE_HEVC
                        }
                        ListElement {
                            text: qsTr("AV1 (Experimental)")
                            val: StreamingPreferences.VCC_FORCE_AV1
                        }
                    }
                    // ::onActivated must be used, as it only listens for when the index is changed by a human
                    onActivated : {
                        if (enabled) {
                            StreamingPreferences.videoCodecConfig = codecListModel.get(currentIndex).val
                        }
                    }
                }

                // Vibemis (codec guidance): contextual guidance when AV1 is forced. AV1 gives better
                // quality-per-bit (great on a bandwidth-limited handheld) but needs a host + GPU that
                // can encode it; otherwise the stream falls back or fails. Shown only for AV1.
                Label {
                    width: parent.width
                    visible: StreamingPreferences.videoCodecConfig === StreamingPreferences.VCC_FORCE_AV1
                    text: qsTr("AV1 offers better quality at the same bitrate, but requires an Apollo/Sunshine host with an AV1-capable GPU (e.g. NVIDIA RTX 40, AMD RX 7000, Intel Arc). If streaming fails or falls back, choose \"Automatic\".")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.info
                    topPadding: VbTokens.space1
                }

                // Preferred renderer backend
                Label {
                    width: parent.width
                    text: qsTr("Preferred renderer")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    topPadding: VbTokens.space3
                }

                AutoResizingComboBox {
                    function createModel() {
                        var model = Qt.createQmlObject('import QtQuick 2.0; ListModel {}', parent, '')

                        model.append({ text: qsTr("Auto (Vulkan, fallback to OpenGL)"), val: StreamingPreferences.RB_AUTO })
                        model.append({ text: qsTr("Vulkan"), val: StreamingPreferences.RB_VULKAN })
                        model.append({ text: qsTr("OpenGL"), val: StreamingPreferences.RB_OPENGL })
                        return model
                    }

                    function reinitialize() {
                        model = createModel()
                        currentIndex = 0
                        var saved = StreamingPreferences.rendererBackend
                        for (var i = 0; i < model.count; i++) {
                            if (model.get(i).val === saved) {
                                currentIndex = i
                                break
                            }
                        }
                        activated(currentIndex)
                    }

                    Component.onCompleted: {
                        reinitialize()
                        languageChanged.connect(reinitialize)
                    }

                    id: rendererBackendComboBox
                    textRole: "text"
                    onActivated: {
                        StreamingPreferences.rendererBackend = model.get(currentIndex).val
                    }
                }

                VbToggleRow {
                    id: enableHdr
                    text: qsTr("Enable HDR")

                    enabled: SystemProperties.supportsHdr
                    checked: enabled && StreamingPreferences.enableHdr
                    onCheckedChanged: {
                        StreamingPreferences.enableHdr = checked
                    }

                    // Updating StreamingPreferences.videoCodecConfig is handled above

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: enabled ?
                                      qsTr("The stream will be HDR-capable, but some games may require an HDR monitor on your host PC to enable HDR mode.")
                                    :
                                      qsTr("HDR streaming is not supported on this PC.")
                }

                // Vibemis: companion checkbox under "Enable HDR". When unchecked,
                // the client keeps the HDR setting but does NOT actually ask the
                // host for HDR pixels — fixing the wash-out on SDR displays like
                // the Legion Go S Z2 LCD, most Steam Decks, etc.
                VbToggleRow {
                    id: displayHdrCapability
                    text: qsTr("    My display supports HDR")

                    visible: enableHdr.checked
                    enabled: enableHdr.checked
                    checked: StreamingPreferences.displayHdrCapability
                    onCheckedChanged: {
                        StreamingPreferences.displayHdrCapability = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 6000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Uncheck this if HDR-streamed content looks washed out, dim, or color-shifted. " +
                                       "Many Linux handhelds (Steam Deck LCD, Legion Go S Z2, etc.) can decode HDR but " +
                                       "their display panels can't actually show HDR — leaving this checked makes the picture look wrong. " +
                                       "Unchecking keeps the HDR codec path off; re-check it later if you connect an HDR display.")
                }

                // Vibemis: client-side HDR tone-mapping toggle.
                // When on, the Vulkan renderer tone-maps HDR content down to SDR on this
                // device (rather than passing HDR through to the display). Effective only
                // on the Vulkan/libplacebo renderer, which is the HDR-capable one on Linux.
                VbToggleRow {
                    id: hdrTonemapping
                    text: qsTr("    Tone-map HDR to SDR on this device (Experimental)")

                    visible: enableHdr.checked
                    enabled: enableHdr.checked
                    checked: StreamingPreferences.hdrTonemapping
                    onCheckedChanged: {
                        StreamingPreferences.hdrTonemapping = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 6000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Force the client to tone-map HDR content down to SDR instead of sending HDR to your display. " +
                                       "Turn this ON if your display reports HDR support but HDR looks too dim, over-saturated, or wrong, " +
                                       "and you'd rather view a tone-mapped SDR image. Leave OFF (default) to pass HDR through to HDR-capable displays. " +
                                       "Applies on the Vulkan renderer (Steam Deck / most Linux handhelds).")
                }

                VbToggleRow {
                    id: enableYUV444
                    text: qsTr("Enable YUV 4:4:4 (Experimental)")

                    checked: StreamingPreferences.enableYUV444
                    onCheckedChanged: {
                        // This is called on init, so only reset to default bitrate when checked state changes.
                        if (StreamingPreferences.enableYUV444 != checked) {
                            StreamingPreferences.enableYUV444 = checked
                            if (StreamingPreferences.autoAdjustBitrate) {
                                StreamingPreferences.bitrateKbps = StreamingPreferences.getDefaultBitrate(StreamingPreferences.width,
                                                                                                          StreamingPreferences.height,
                                                                                                          StreamingPreferences.fps,
                                                                                                          StreamingPreferences.enableYUV444);
                                slider.value = StreamingPreferences.bitrateKbps
                            }
                        }
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: enabled ?
                                      qsTr("Good for streaming desktop and text-heavy games, but not recommended for fast-paced games.")
                                    :
                                      qsTr("YUV 4:4:4 is not supported on this PC.")
                }
            }
        }

        // Restyled to the Video-page card pattern. Bindings unchanged.
        VbSettingsCard {
            id: hostSettingsGroupBox
            visible: settingsPage.category === 3
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Host Settings")
                }

                VbToggleRow {
                    id: optimizeGameSettingsCheck
                    text: qsTr("Optimize game settings for streaming")
                    checked: StreamingPreferences.gameOptimizations
                    onCheckedChanged: {
                        StreamingPreferences.gameOptimizations = checked
                    }
                }

                VbToggleRow {
                    id: quitAppAfter
                    text: qsTr("Quit app on host PC after ending stream")
                    checked: StreamingPreferences.quitAppAfter
                    onCheckedChanged: {
                        StreamingPreferences.quitAppAfter = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("This will close the app or game you are streaming when you end your stream. You will lose any unsaved progress!")
                }

                VbToggleRow {
                    id: autoReconnectCheck
                    text: qsTr("Automatically reconnect if the stream drops")
                    checked: StreamingPreferences.autoReconnect
                    onCheckedChanged: {
                        StreamingPreferences.autoReconnect = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("If a stream ends unexpectedly (a network blip or the host waking), Couchmis will try to reconnect automatically.")
                }
            }
        }

        // BL-2263 (Settings IA): connection/discovery toggles relocated here from the
        // Advanced page - they are Streaming concerns. Bindings unchanged.
        VbSettingsCard {
            id: connectionGroupBox
            visible: settingsPage.category === 3
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Connection")
                }

                VbToggleRow {
                    id: enableMdns
                    text: qsTr("Automatically find PCs on the local network (Recommended)")
                    checked: StreamingPreferences.enableMdns
                    onCheckedChanged: {
                        // This is called on init, so only do the work if we've
                        // actually changed the value.
                        if (StreamingPreferences.enableMdns != checked) {
                            StreamingPreferences.enableMdns = checked

                            // Restart polling so the mDNS change takes effect
                            if (window.pollingActive) {
                                ComputerManager.stopPollingAsync()
                                ComputerManager.startPolling()
                            }
                        }
                    }
                }

                VbToggleRow {
                    id: detectNetworkBlocking
                    text: qsTr("Automatically detect blocked connections (Recommended)")
                    checked: StreamingPreferences.detectNetworkBlocking
                    onCheckedChanged: {
                        StreamingPreferences.detectNetworkBlocking = checked
                    }
                }
            }
        }

        // Restyled to the Video-page card pattern (VbSettingsCard + Sora header +
        // VbToggleRow rows). Bindings, visibility logic and tooltips are unchanged.
        VbSettingsCard {
            id: artemisStreamingGroupBox
            visible: settingsPage.category === 3
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Couchmis Streaming Enhancements")
                }

                Label {
                    width: parent.width
                    text: qsTr("These features require an Apollo / Vibepollo host (they use Apollo's extended protocol — not available with plain Sunshine or GeForce Experience).")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.ink2
                }

                // Virtual Display Control
                VbToggleRow {
                    id: virtualDisplayCheck
                    text: qsTr("Use Virtual Display")
                    checked: StreamingPreferences.useVirtualDisplay
                    onCheckedChanged: {
                        StreamingPreferences.useVirtualDisplay = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Creates a virtual display on the host for streaming. Requires an Apollo / Vibepollo host - not available with plain Sunshine/GeForce Experience.")
                }

                // Vibemis: clarify the virtual-display behavior, which commonly confuses
                // new users. Apollo auto-creates a per-client virtual display matching the
                // resolution/refresh you select above — ideal on a handheld so you don't have to
                // change the host's physical display. Shown contextually based on the toggle.
                Label {
                    width: parent.width
                    visible: virtualDisplayCheck.checked
                    text: qsTr("✓ Your Apollo / Vibepollo host will create a virtual display matching your selected resolution and refresh rate — recommended on a handheld (the host's physical monitor is left untouched).")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.live
                    leftPadding: VbTokens.space2
                }
                Label {
                    width: parent.width
                    visible: !virtualDisplayCheck.checked
                    text: qsTr("Without a virtual display, the stream uses the host's current physical display resolution. Enable this with an Apollo / Vibepollo host to match this device's resolution automatically.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.ink2
                    leftPadding: VbTokens.space2
                }

                // Resolution Scaling
                VbToggleRow {
                    id: resolutionScalingCheck
                    text: qsTr("Enable Resolution Scaling")
                    checked: StreamingPreferences.enableResolutionScaling
                    onCheckedChanged: {
                        StreamingPreferences.enableResolutionScaling = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Scales the stream resolution. Useful for improving performance on lower-end devices or increasing quality on high-DPI displays.")
                }

                Row {
                    spacing: VbTokens.space3
                    visible: StreamingPreferences.enableResolutionScaling
                    width: parent.width

                    Label {
                        id: scaleFactorLabel
                        text: qsTr("Scale Factor:")
                        font.pixelSize: VbTokens.typeHelp
                        font.family: VbTokens.fontText
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Slider {
                        id: resolutionScaleSlider
                        // Read by the hint bar ("Change" with the d-pad).
                        property bool vbChangeable: true
                        implicitHeight: VbTokens.px(48)
                        from: 50    // 50%
                        to: 200     // 200%
                        stepSize: 5
                        value: StreamingPreferences.resolutionScaleFactor

                        // This Slider sits in a plain Row and its background derives
                        // width from availableWidth (contributing no implicitWidth), so without
                        // an explicit width it collapsed to ~0px and the handle was undraggable.
                        // Mirror the Video-page bitrate slider: fill the row between the labels.
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - scaleFactorLabel.width - scaleValueLabel.width - (2 * parent.spacing)

                        // Guarantee one arrow / d-pad press moves exactly one stepSize
                        // (5). The default handling was observed stepping twice (+10); overriding
                        // Left/Right with a single accepted increase()/decrease() forces one step
                        // per press and stops Left from bubbling to the Flickable's focus-return
                        // handler mid-adjustment. Range 50-200 / stepSize 5 unchanged.
                        Keys.onLeftPressed: { resolutionScaleSlider.decrease(); event.accepted = true }
                        Keys.onRightPressed: { resolutionScaleSlider.increase(); event.accepted = true }

                        // Same track/handle recipe as the Video page's bitrate slider.
                        background: Rectangle {
                            x: resolutionScaleSlider.leftPadding
                            y: resolutionScaleSlider.topPadding + resolutionScaleSlider.availableHeight / 2 - height / 2
                            width: resolutionScaleSlider.availableWidth
                            height: VbTokens.px(10)
                            radius: height / 2
                            color: VbTokens.surface2
                            Rectangle {
                                width: resolutionScaleSlider.visualPosition * parent.width
                                height: parent.height
                                radius: height / 2
                                color: VbTokens.ink
                            }
                        }
                        handle: Rectangle {
                            x: resolutionScaleSlider.leftPadding + resolutionScaleSlider.visualPosition * (resolutionScaleSlider.availableWidth - width)
                            y: resolutionScaleSlider.topPadding + resolutionScaleSlider.availableHeight / 2 - height / 2
                            // Focused: a bigger handle (the slider has no row fill of its own).
                            width: resolutionScaleSlider.activeFocus ? VbTokens.px(40) : VbTokens.px(28)
                            height: width
                            radius: width / 2
                            color: VbTokens.ink
                            Behavior on width { NumberAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
                        }

                        onValueChanged: {
                            StreamingPreferences.resolutionScaleFactor = value
                        }
                    }

                    Label {
                        id: scaleValueLabel
                        text: resolutionScaleSlider.value + "%"
                        font.pixelSize: VbTokens.typeHelp
                        font.family: VbTokens.fontText
                        anchors.verticalCenter: parent.verticalCenter
                        width: VbTokens.px(90)
                    }
                }
            }
        }

        // Restyled to the Video-page card pattern. Bindings unchanged.
        VbSettingsCard {
            id: audioSettingsGroupBox
            visible: settingsPage.category === 1
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Audio Settings")
                }

                Label {
                    width: parent.width
                    id: resAudioTitle
                    text: qsTr("Audio configuration")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                }

                AutoResizingComboBox {
                    // ignore setting the index at first, and actually set it when the component is loaded
                    Component.onCompleted: {
                        var saved_audio = StreamingPreferences.audioConfig
                        currentIndex = 0
                        for (var i = 0; i < audioListModel.count; i++) {
                            var el_audio = audioListModel.get(i).val;
                            if (saved_audio === el_audio) {
                                currentIndex = i
                                break
                            }
                        }
                        activated(currentIndex)
                    }

                    id: audioComboBox
                    textRole: "text"
                    model: ListModel {
                        id: audioListModel
                        ListElement {
                            text: qsTr("Stereo")
                            val: StreamingPreferences.AC_STEREO
                        }
                        ListElement {
                            text: qsTr("5.1 surround sound")
                            val: StreamingPreferences.AC_51_SURROUND
                        }
                        ListElement {
                            text: qsTr("7.1 surround sound")
                            val: StreamingPreferences.AC_71_SURROUND
                        }
                    }
                    // ::onActivated must be used, as it only listens for when the index is changed by a human
                    onActivated : {
                        StreamingPreferences.audioConfig = audioListModel.get(currentIndex).val
                    }
                }


                VbToggleRow {
                    id: audioPcCheck
                    text: qsTr("Mute host PC speakers while streaming")
                    checked: !StreamingPreferences.playAudioOnHost
                    onCheckedChanged: {
                        StreamingPreferences.playAudioOnHost = !checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("You must restart any game currently in progress for this setting to take effect")
                }

                VbToggleRow {
                    id: muteOnFocusLossCheck
                    text: qsTr("Mute audio stream when Couchmis is not the active window")
                    visible: SystemProperties.hasDesktopEnvironment
                    checked: StreamingPreferences.muteOnFocusLoss
                    onCheckedChanged: {
                        StreamingPreferences.muteOnFocusLoss = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Mutes Couchmis's audio when you Alt+Tab out of the stream or click on a different window.")
                }

                VbToggleRow {
                    id: enableMicrophoneCheck
                    text: qsTr("Enable microphone streaming")
                    checked: StreamingPreferences.enableMicrophone
                    onCheckedChanged: {
                        StreamingPreferences.enableMicrophone = checked
                        StreamingPreferences.refreshMicrophoneMonitor()
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Streams your microphone audio to the host PC when the host supports microphone passthrough.")
                }

                AutoResizingComboBox {
                    id: microphoneDeviceComboBox
                    width: parent.width
                    enabled: enableMicrophoneCheck.checked
                    model: [qsTr("Default system microphone")].concat(StreamingPreferences.microphoneDevices)

                    function syncSelection() {
                        const savedDevice = StreamingPreferences.microphoneDevice
                        currentIndex = 0
                        for (let i = 0; i < StreamingPreferences.microphoneDevices.length; i++) {
                            if (StreamingPreferences.microphoneDevices[i] === savedDevice) {
                                currentIndex = i + 1
                                return
                            }
                        }
                    }

                    Component.onCompleted: {
                        StreamingPreferences.refreshMicrophoneDevices()
                        syncSelection()
                    }

                    onActivated: {
                        StreamingPreferences.microphoneDevice = currentIndex === 0 ?
                            "" : StreamingPreferences.microphoneDevices[currentIndex - 1]
                        StreamingPreferences.refreshMicrophoneMonitor()
                    }

                    Connections {
                        target: StreamingPreferences

                        function onMicrophoneDevicesChanged() {
                            microphoneDeviceComboBox.syncSelection()
                        }
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Choose which local microphone Couchmis captures. Leave this on the default option to follow your system input device.")
                }

                Label {
                    width: parent.width
                    text: qsTr("Microphone input preview")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                }

                Rectangle {
                    width: parent.width
                    height: VbTokens.px(16)
                    radius: height / 2
                    color: VbTokens.surface2
                    border.width: StreamingPreferences.microphoneMonitorSignalDetected ? 1 : 0
                    border.color: VbTokens.live

                    Rectangle {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(6, parent.width * StreamingPreferences.microphoneMonitorLevel)
                        height: parent.height
                        radius: parent.radius
                        visible: StreamingPreferences.microphoneMonitorLevel > 0.001
                        color: StreamingPreferences.microphoneMonitorSignalDetected ? VbTokens.live : VbTokens.ink2
                    }
                }

                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    text: StreamingPreferences.microphoneMonitorStatus + "\n" +
                          (StreamingPreferences.microphoneMonitorSignalDetected ?
                               qsTr("Input detected on the selected microphone.") :
                               qsTr("No microphone input detected yet."))
                }
            }
        }

        // Restyled to the Video-page card pattern. Bindings unchanged.
        VbSettingsCard {
            id: uiSettingsGroupBox
            visible: settingsPage.category === 4
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Appearance")
                }

                // TV-style choice rows. Each writes its StreamingPreferences property directly;
                // VbTokens binds to these, so the page re-themes / re-scales / swaps glyphs
                // live. Persisted by StreamingPreferences.save() like every other setting here
                // (StackView.onDeactivating, Component.onDestruction, aboutToQuit).
                VbChoiceRow {
                    id: themeRow
                    text: qsTr("Theme")
                    options: [qsTr("Dark"), qsTr("Light")]
                    current: StreamingPreferences.uiTheme
                    help: qsTr("Light suits a bright room. Dark is easier on the eyes at night.")
                    onPicked: function(index) { StreamingPreferences.uiTheme = index }
                }

                VbChoiceRow {
                    id: interfaceSizeRow
                    text: qsTr("Interface size")
                    options: VbTokens.scaleSteps.map(function(v) { return Math.round(v * 100) + " %" })
                    current: StreamingPreferences.uiScaleIndex
                    help: qsTr("Scales text, tiles and button hints.")
                    onPicked: function(index) { StreamingPreferences.uiScaleIndex = index }
                }

                VbChoiceRow {
                    id: glyphFamilyRow
                    text: qsTr("Button glyphs")
                    options: [qsTr("Automatic"), "Xbox", "PlayStation", "Nintendo", qsTr("Neutral"), qsTr("Keyboard")]
                    current: StreamingPreferences.uiGlyphFamily
                    help: qsTr("Automatic follows what you touched last: a controller or the keyboard.")
                    onPicked: function(index) { StreamingPreferences.uiGlyphFamily = index }
                }

                // One help line for the focused choice row only. Kept in the layout when empty
                // so moving focus in and out does not shift the rows below.
                Text {
                    width: parent.width
                    text: themeRow.activeFocus ? themeRow.help
                        : interfaceSizeRow.activeFocus ? interfaceSizeRow.help
                        : glyphFamilyRow.activeFocus ? glyphFamilyRow.help
                        : " "
                    font.family: VbTokens.fontText
                    font.pixelSize: VbTokens.typeHelp
                    color: VbTokens.ink2
                    wrapMode: Text.Wrap
                    topPadding: VbTokens.px(4)
                    bottomPadding: VbTokens.px(12)
                }

                VbToggleRow {
                    id: showHintsCheck
                    text: qsTr("Button hints")
                    checked: StreamingPreferences.uiShowHints
                    onCheckedChanged: StreamingPreferences.uiShowHints = checked
                    ToolTip.text: qsTr("Show what each button does at the bottom of every screen.")
                    ToolTip.delay: 1000
                    ToolTip.visible: hovered
                }

                // Gate for the controller-nav UI sounds (UiSoundManager)
                VbToggleRow {
                    id: uiSoundsCheck
                    text: qsTr("Navigation sounds")
                    checked: StreamingPreferences.uiSounds
                    onCheckedChanged: StreamingPreferences.uiSounds = checked
                    ToolTip.text: qsTr("Play a short sound when moving focus or activating items with the gamepad or keyboard, including the in-stream Quick Menu.")
                    ToolTip.delay: 1000
                    ToolTip.visible: hovered
                }

                VbSectionHeader {
                    text: qsTr("Window and language")
                    topPadding: VbTokens.px(32)
                }

                Label {
                    width: parent.width
                    id: languageTitle
                    text: qsTr("Language")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                }

                AutoResizingComboBox {
                    // ignore setting the index at first, and actually set it when the component is loaded
                    Component.onCompleted: {
                        var saved_language = StreamingPreferences.language
                        currentIndex = 0
                        for (var i = 0; i < languageListModel.count; i++) {
                            var el_language = languageListModel.get(i).val;
                            if (saved_language === el_language) {
                                currentIndex = i
                                break
                            }
                        }

                        activated(currentIndex)
                    }

                    id: languageComboBox
                    textRole: "text"
                    model: ListModel {
                        id: languageListModel
                        ListElement {
                            text: qsTr("Automatic")
                            val: StreamingPreferences.LANG_AUTO
                        }
                        ListElement {
                            text: "Deutsch" // German
                            val: StreamingPreferences.LANG_DE
                        }
                        ListElement {
                            text: "English"
                            val: StreamingPreferences.LANG_EN
                        }
                        ListElement {
                            text: "Français" // French
                            val: StreamingPreferences.LANG_FR
                        }
                        ListElement {
                            text: "简体中文" // Simplified Chinese
                            val: StreamingPreferences.LANG_ZH_CN
                        }
                        ListElement {
                            text: "Norwegian Bokmål"
                            val: StreamingPreferences.LANG_NB_NO
                        }
                        ListElement {
                            text: "русский" // Russian
                            val: StreamingPreferences.LANG_RU
                        }
                        ListElement {
                            text: "Español" // Spanish
                            val: StreamingPreferences.LANG_ES
                        }
                        ListElement {
                            text: "日本語" // Japanese
                            val: StreamingPreferences.LANG_JA
                        }
                        ListElement {
                            text: "Tiếng Việt" // Vietnamese
                            val: StreamingPreferences.LANG_VI
                        }
                        ListElement {
                            text: "ภาษาไทย" // Thai
                            val: StreamingPreferences.LANG_TH
                        }
                        ListElement {
                            text: "한국어" // Korean
                            val: StreamingPreferences.LANG_KO
                        }
                        ListElement {
                            text: "Magyar" // Hungarian
                            val: StreamingPreferences.LANG_HU
                        }
                        ListElement {
                            text: "Nederlands" // Dutch
                            val: StreamingPreferences.LANG_NL
                        }
                        ListElement {
                            text: "Svenska" // Swedish
                            val: StreamingPreferences.LANG_SV
                        }
                        ListElement {
                            text: "Türkçe" // Turkish
                            val: StreamingPreferences.LANG_TR
                        }
                        /* ListElement {
                            text: "Українська" // Ukrainian
                            val: StreamingPreferences.LANG_UK
                        } */
                        ListElement {
                            text: "繁體中文" // Traditional Chinese
                            val: StreamingPreferences.LANG_ZH_TW
                        }
                        ListElement {
                            text: "Português" // Portuguese
                            val: StreamingPreferences.LANG_PT
                        }
                        ListElement {
                            text: "Português do Brasil" // Brazilian Portuguese
                            val: StreamingPreferences.LANG_PT_BR
                        }
                        ListElement {
                            text: "Ελληνικά" // Greek
                            val: StreamingPreferences.LANG_EL
                        }
                        ListElement {
                            text: "Italiano" // Italian
                            val: StreamingPreferences.LANG_IT
                        }
                        /* ListElement {
                            text: "हिन्दी, हिंदी" // Hindi
                            val: StreamingPreferences.LANG_HI
                        } */
                        ListElement {
                            text: "Język polski" // Polish
                            val: StreamingPreferences.LANG_PL
                        }
                        ListElement {
                            text: "Čeština" // Czech
                            val: StreamingPreferences.LANG_CS
                        }
                        /* ListElement {
                            text: "עִבְרִית" // Hebrew
                            val: StreamingPreferences.LANG_HE
                        } */
                        /* ListElement {
                            text: "کرمانجیی خواروو" // Central Kurdish
                            val: StreamingPreferences.LANG_CKB
                        } */
                        /* ListElement {
                            text: "Lietuvių kalba" // Lithuanian
                            val: StreamingPreferences.LANG_LT
                        } */
                        /* ListElement {
                            text: "Eesti" // Estonian
                            val: StreamingPreferences.LANG_ET
                        } */
                        ListElement {
                            text: "Български" // Bulgarian
                            val: StreamingPreferences.LANG_BG
                        }
                        /* ListElement {
                            text: "Esperanto"
                            val: StreamingPreferences.LANG_EO
                        } */
                        ListElement {
                            text: "தமிழ்" // Tamil
                            val: StreamingPreferences.LANG_TA
                        }
                    }
                    // ::onActivated must be used, as it only listens for when the index is changed by a human
                    onActivated : {
                        // Retranslating is expensive, so only do it if the language actually changed
                        var new_language = languageListModel.get(currentIndex).val
                        if (StreamingPreferences.language !== new_language) {
                            StreamingPreferences.language = languageListModel.get(currentIndex).val
                            if (!StreamingPreferences.retranslate()) {
                                ToolTip.show(qsTr("You must restart Couchmis for this change to take effect"), 5000)
                            }
                            else {
                                // Force the back operation to pop any AppView pages that exist.
                                // The AppView stops working after retranslate() for some reason.
                                window.clearOnBack = true

                                // Signal other controls to adjust their text
                                languageChanged()
                            }
                        }
                    }
                }

                Label {
                    width: parent.width
                    id: uiDisplayModeTitle
                    text: qsTr("GUI display mode")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    visible: SystemProperties.hasDesktopEnvironment
                }

                AutoResizingComboBox {
                    // ignore setting the index at first, and actually set it when the component is loaded
                    Component.onCompleted: {
                        if (!visible) {
                            // Do nothing if the control won't even be visible
                            return
                        }

                        var saved_uidisplaymode = StreamingPreferences.uiDisplayMode
                        currentIndex = 0
                        for (var i = 0; i < uiDisplayModeListModel.count; i++) {
                            var el_uidisplaymode = uiDisplayModeListModel.get(i).val;
                            if (saved_uidisplaymode === el_uidisplaymode) {
                                currentIndex = i
                                break
                            }
                        }

                        activated(currentIndex)
                    }

                    id: uiDisplayModeComboBox
                    visible: SystemProperties.hasDesktopEnvironment
                    textRole: "text"
                    model: ListModel {
                        id: uiDisplayModeListModel
                        ListElement {
                            text: qsTr("Windowed")
                            val: StreamingPreferences.UI_WINDOWED
                        }
                        ListElement {
                            text: qsTr("Maximized")
                            val: StreamingPreferences.UI_MAXIMIZED
                        }   
                        ListElement {
                            text: qsTr("Fullscreen")
                            val: StreamingPreferences.UI_FULLSCREEN
                        }
                    }
                    // ::onActivated must be used, as it only listens for when the index is changed by a human
                    onActivated : {
                        StreamingPreferences.uiDisplayMode = uiDisplayModeListModel.get(currentIndex).val
                    }
                }

                VbSectionHeader {
                    text: qsTr("Notifications and system")
                    topPadding: VbTokens.px(32)
                }

                VbToggleRow {
                    id: connectionWarningsCheck
                    text: qsTr("Show connection quality warnings")
                    checked: StreamingPreferences.connectionWarnings
                    onCheckedChanged: {
                        StreamingPreferences.connectionWarnings = checked
                    }
                }

                VbToggleRow {
                    id: configurationWarningsCheck
                    text: qsTr("Show configuration warnings")
                    checked: StreamingPreferences.configurationWarnings
                    onCheckedChanged: {
                        StreamingPreferences.configurationWarnings = checked
                    }
                }

                VbToggleRow {
                    visible: SystemProperties.hasDiscordIntegration
                    id: discordPresenceCheck
                    text: qsTr("Discord Rich Presence integration")
                    checked: StreamingPreferences.richPresence
                    onCheckedChanged: {
                        StreamingPreferences.richPresence = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Updates your Discord status to display the name of the game you're streaming.")
                }

                VbToggleRow {
                    id: keepAwakeCheck
                    text: qsTr("Keep the display awake while streaming")
                    checked: StreamingPreferences.keepAwake
                    onCheckedChanged: {
                        StreamingPreferences.keepAwake = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Prevents the screensaver from starting or the display from going to sleep while streaming.")
                }

                Label {
                    width: parent.width
                    text: qsTr("Settings backup")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    topPadding: VbTokens.space2
                }

                Row {
                    spacing: VbTokens.space2

                    Button {
                        text: qsTr("Export settings")
                        onClicked: {
                            var p = StreamingPreferences.exportSettings()
                            settingsBackupStatus.text = p
                                ? qsTr("Exported to %1").arg(p)
                                : qsTr("Export failed")
                        }
                        ToolTip.delay: 1000
                        ToolTip.timeout: 5000
                        ToolTip.visible: hovered
                        ToolTip.text: qsTr("Save all Couchmis settings to ~/vibemis-settings.ini for backup or to copy to another device.")
                    }

                    Button {
                        text: qsTr("Import settings")
                        onClicked: {
                            settingsBackupStatus.text = StreamingPreferences.importSettings()
                                ? qsTr("Imported from ~/vibemis-settings.ini — reopen Settings or restart to see all values.")
                                : qsTr("No backup found at ~/vibemis-settings.ini")
                        }
                        ToolTip.delay: 1000
                        ToolTip.timeout: 5000
                        ToolTip.visible: hovered
                        ToolTip.text: qsTr("Load settings previously exported to ~/vibemis-settings.ini.")
                    }
                }

                Label {
                    id: settingsBackupStatus
                    width: parent.width
                    text: ""
                    visible: text !== ""
                    color: VbTokens.ink
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                }
            }
        }

        // BL-2263 (Settings IA): performance-overlay controls relocated here from the
        // Advanced page - client UI appearance/behavior. The enabled/visible chains to
        // showPerformanceOverlay (file-scoped id) are unchanged.
        VbSettingsCard {
            id: perfOverlayGroupBox
            visible: settingsPage.category === 4
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Performance Overlay")
                }

                VbToggleRow {
                    id: showPerformanceOverlay
                    text: qsTr("Show performance stats while streaming")
                    checked: StreamingPreferences.showPerformanceOverlay
                    onCheckedChanged: {
                        StreamingPreferences.showPerformanceOverlay = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Display real-time stream performance information while streaming.") + "\n\n" +
                                  qsTr("You can toggle it at any time while streaming using Ctrl+Alt+Shift+S or Select+L1+R1+X.") + "\n\n" +
                                  qsTr("The performance overlay is not supported on Steam Link or Raspberry Pi.")
                }

                VbToggleRow {
                    id: compactPerformanceOverlay
                    text: qsTr("Compact performance overlay")
                    enabled: showPerformanceOverlay.checked
                    checked: StreamingPreferences.compactPerformanceOverlay
                    onCheckedChanged: {
                        StreamingPreferences.compactPerformanceOverlay = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Show the stats as a single compact line (fps, resolution, latency, dropped frames) instead of the full multi-line block — easier to read on a handheld screen.")
                }

                VbToggleRow {
                    id: perfOverlayShowClock
                    text: qsTr("Show clock in the performance overlay")
                    enabled: showPerformanceOverlay.checked
                    checked: StreamingPreferences.perfOverlayShowClock
                    onCheckedChanged: {
                        StreamingPreferences.perfOverlayShowClock = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Add a wall-clock time (HH:MM:SS) line to the top of the performance overlay.") + "\n\n" +
                                  qsTr("Useful on a handheld in Game Mode, where the system clock is hidden while streaming.")
                }

                Label {
                    width: parent.width
                    id: perfOverlayTextSizeTitle
                    text: qsTr("Performance overlay text size")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    visible: showPerformanceOverlay.checked
                }

                AutoResizingComboBox {
                    id: perfOverlayTextSizeComboBox
                    visible: showPerformanceOverlay.checked
                    textRole: "text"
                    model: ListModel {
                        id: perfOverlayTextSizeListModel
                        ListElement {
                            text: qsTr("Small")
                            val: StreamingPreferences.PERF_TEXT_SMALL
                        }
                        ListElement {
                            text: qsTr("Normal")
                            val: StreamingPreferences.PERF_TEXT_NORMAL
                        }
                        ListElement {
                            text: qsTr("Large")
                            val: StreamingPreferences.PERF_TEXT_LARGE
                        }
                    }
                    Component.onCompleted: {
                        var saved = StreamingPreferences.perfOverlayTextSize
                        currentIndex = 0
                        for (var i = 0; i < perfOverlayTextSizeListModel.count; i++) {
                            if (perfOverlayTextSizeListModel.get(i).val === saved) {
                                currentIndex = i
                                break
                            }
                        }
                    }
                    // ::onActivated only fires on human-driven index changes
                    onActivated: {
                        StreamingPreferences.perfOverlayTextSize = perfOverlayTextSizeListModel.get(currentIndex).val
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Adjust the size of the performance overlay text. Takes effect the next time you start a stream.")
                }

                Label {
                    width: parent.width
                    id: perfOverlayPositionTitle
                    text: qsTr("Performance overlay position")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    visible: showPerformanceOverlay.checked
                }

                AutoResizingComboBox {
                    id: perfOverlayPositionComboBox
                    visible: showPerformanceOverlay.checked
                    textRole: "text"
                    model: ListModel {
                        id: perfOverlayPositionListModel
                        ListElement {
                            text: qsTr("Top left")
                            val: StreamingPreferences.POS_TOP_LEFT
                        }
                        ListElement {
                            text: qsTr("Top right")
                            val: StreamingPreferences.POS_TOP_RIGHT
                        }
                        ListElement {
                            text: qsTr("Bottom left")
                            val: StreamingPreferences.POS_BOTTOM_LEFT
                        }
                        ListElement {
                            text: qsTr("Bottom right")
                            val: StreamingPreferences.POS_BOTTOM_RIGHT
                        }
                    }
                    Component.onCompleted: {
                        var saved = StreamingPreferences.perfOverlayPosition
                        currentIndex = 0
                        for (var i = 0; i < perfOverlayPositionListModel.count; i++) {
                            if (perfOverlayPositionListModel.get(i).val === saved) {
                                currentIndex = i
                                break
                            }
                        }
                    }
                    // ::onActivated only fires on human-driven index changes
                    onActivated: {
                        StreamingPreferences.perfOverlayPosition = perfOverlayPositionListModel.get(currentIndex).val
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Choose which corner of the screen the performance overlay appears in.")
                }
            }
        }
    }

    Column {
        id: settingsColumn2
        anchors.top: settingsColumn1.bottom
        anchors.left: settingsColumn1.left
        width: settingsFlick.width
        padding: 0
        leftPadding: settingsPage.rowInset
        rightPadding: settingsPage.rowInset
        // Only the Streaming category has groups in both columns: keep the group gap there.
        topPadding: settingsColumn1.height > settingsColumn1.topPadding + 1 ? settingsColumn1.spacing : 0
        spacing: settingsColumn1.spacing

        // Restyled to the Video-page card pattern. Bindings unchanged. The
        // capture-shortcuts checkbox + mode combo were a side-by-side Row; the toggle row is
        // full-width now, so the combo moved directly below it (layout only — same ids,
        // same enabled/checked logic).
        VbSettingsCard {
            id: inputSettingsGroupBox
            visible: settingsPage.category === 2
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Input Settings")
                }

                VbToggleRow {
                    id: absoluteMouseCheck
                    text: qsTr("Optimize mouse for remote desktop instead of games")
                    checked: StreamingPreferences.absoluteMouseMode
                    onCheckedChanged: {
                        StreamingPreferences.absoluteMouseMode = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 10000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("This enables seamless mouse control without capturing the client's mouse cursor. It is ideal for remote desktop usage but will not work in most games.") + " " +
                                  qsTr("You can toggle this while streaming using Ctrl+Alt+Shift+M.") + "\n\n" +
                                  qsTr("NOTE: Due to a bug in GeForce Experience, this option may not work properly if your host PC has multiple monitors.")
                }

                VbToggleRow {
                    id: captureSysKeysCheck
                    text: qsTr("Capture system keyboard shortcuts")
                    enabled: SystemProperties.hasDesktopEnvironment
                    checked: StreamingPreferences.captureSysKeysMode !== StreamingPreferences.CSK_OFF || !SystemProperties.hasDesktopEnvironment

                    ToolTip.delay: 1000
                    ToolTip.timeout: 10000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("This enables the capture of system-wide keyboard shortcuts like Alt+Tab that would normally be handled by the client OS while streaming.") + "\n\n" +
                                  qsTr("NOTE: Certain keyboard shortcuts like Ctrl+Alt+Del on Windows cannot be intercepted by any application, including Couchmis.")
                }

                AutoResizingComboBox {
                    // ignore setting the index at first, and actually set it when the component is loaded
                    Component.onCompleted: {
                        if (!visible) {
                            // Do nothing if the control won't even be visible
                            return
                        }

                        var saved_syskeysmode = StreamingPreferences.captureSysKeysMode
                        currentIndex = 0
                        for (var i = 0; i < captureSysKeysModeListModel.count; i++) {
                            var el_syskeysmode = captureSysKeysModeListModel.get(i).val;
                            if (saved_syskeysmode === el_syskeysmode) {
                                currentIndex = i
                                break
                            }
                        }

                        activated(currentIndex)
                    }

                    enabled: captureSysKeysCheck.checked && captureSysKeysCheck.enabled
                    textRole: "text"
                    model: ListModel {
                        id: captureSysKeysModeListModel
                        ListElement {
                            text: qsTr("in fullscreen")
                            val: StreamingPreferences.CSK_FULLSCREEN
                        }
                        ListElement {
                            text: qsTr("always")
                            val: StreamingPreferences.CSK_ALWAYS
                        }
                    }

                    function updatePref() {
                        if (!enabled) {
                            StreamingPreferences.captureSysKeysMode = StreamingPreferences.CSK_OFF
                        }
                        else {
                            StreamingPreferences.captureSysKeysMode = captureSysKeysModeListModel.get(currentIndex).val
                        }
                    }

                    // ::onActivated must be used, as it only listens for when the index is changed by a human
                    onActivated: {
                        updatePref()
                    }

                    // This handles transition of the checkbox state
                    onEnabledChanged: {
                        updatePref()
                    }
                }

                VbToggleRow {
                    id: absoluteTouchCheck
                    text: qsTr("Use touchscreen as a virtual trackpad")
                    checked: !StreamingPreferences.absoluteTouchMode
                    onCheckedChanged: {
                        StreamingPreferences.absoluteTouchMode = !checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("When checked, the touchscreen acts like a trackpad. When unchecked, the touchscreen will directly control the mouse pointer.")
                }

                // BL-2263 (Settings IA): relocated from Streaming/Vibemis Features -
                // client-side touch input, no Apollo dependency.
                // The touch-overlay PREF shipped with a
                // Quick-Menu toggle but never got its Settings row — unfindable outside a
                // stream. Same opt-in default (off).
                VbToggleRow {
                    id: touchOverlayCheck
                    text: qsTr("On-screen touch controls while streaming")
                    checked: StreamingPreferences.enableTouchOverlay
                    onCheckedChanged: {
                        StreamingPreferences.enableTouchOverlay = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Composites three translucent buttons into the stream: MENU (top-left, opens the Quick Menu), KBD (top-right, opens the SteamOS on-screen keyboard) and a touch-mode toggle (next to KBD, switches trackpad/direct touch). Finger taps only — mouse clicks in those corners pass through to the game.") + "\n\n" +
                                  qsTr("Can also be toggled mid-stream from the Quick Menu (\"Touch overlay\").")
                }

                VbToggleRow {
                    id: swapMouseButtonsCheck
                    text: qsTr("Swap left and right mouse buttons")
                    checked: StreamingPreferences.swapMouseButtons
                    onCheckedChanged: {
                        StreamingPreferences.swapMouseButtons = checked
                    }
                }

                VbToggleRow {
                    id: reverseScrollButtonsCheck
                    text: qsTr("Reverse mouse scrolling direction")
                    checked: StreamingPreferences.reverseScrollDirection
                    onCheckedChanged: {
                        StreamingPreferences.reverseScrollDirection = checked
                    }
                }
            }
        }

        // Restyled to the Video-page card pattern. Bindings unchanged.
        VbSettingsCard {
            id: gamepadSettingsGroupBox
            visible: settingsPage.category === 2
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Gamepad Settings")
                }

                Text {
                    id: padTest
                    width: parent.width
                    color: VbTokens.ink2
                    font.family: VbTokens.fontText
                    font.pixelSize: VbTokens.typeHelp
                    lineHeight: 1.2
                    wrapMode: Text.WordWrap
                    Timer {
                        interval: 150
                        running: padTest.visible
                        repeat: true
                        triggeredOnStart: true
                        onTriggered: padTest.text = (SystemProperties.displayServer === "Windows" ?
                            qsTr("Use Gamepad mode or connect a controller in Windows Bluetooth settings. Test LT / RT here.") :
                            SystemProperties.displayServer === "macOS" ?
                            qsTr("Connect via USB or System Settings → Bluetooth, then test LT / RT here.") :
                            qsTr("Bluetooth • Pair in Steam → Settings → Bluetooth, then test LT / RT here. Steam Input may hide the connection type.")) + "\n" + SdlGamepadKeyNavigation.controllerStatus()
                    }
                }

                // Expose the (previously hidden) gamepad remapping screen.
                Button {
                    id: gamepadMapButton
                    // No trailing ellipsis — it read as clipped text on device.
                    text: qsTr("Configure gamepad mapping")
                    onClicked: navigateTo("qrc:/gui/GamepadMapper.qml", "GamepadMapper")
                    ToolTip.text: qsTr("Remap or calibrate connected controllers (paddles, face buttons, sticks).")
                    ToolTip.delay: 1000
                    ToolTip.visible: hovered
                }

                // Redesign live tweaks (State model: showHints). Persisted via prefs.
                Label {
                    width: parent.width
                    id: quickMenuComboTitle
                    text: qsTr("Quick Menu shortcut")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                }

                AutoResizingComboBox {
                    id: quickMenuComboBox
                    textRole: "text"
                    hoverEnabled: true
                    model: ListModel {
                        id: quickMenuComboModel
                        ListElement { text: qsTr("Select + L1 + R1 + Y (default)"); val: 0 }
                        ListElement { text: qsTr("Select + L1 + R1 + B"); val: 1 }
                        ListElement { text: qsTr("L3 + R3 (click both sticks)"); val: 2 }
                        ListElement { text: qsTr("Select + Start"); val: 3 }
                        ListElement { text: qsTr("Back paddle P1"); val: 4 }
                        ListElement { text: qsTr("Back paddle P2"); val: 5 }
                        ListElement { text: qsTr("Back paddle P3"); val: 6 }
                        ListElement { text: qsTr("Back paddle P4"); val: 7 }
                    }

                    function reinitialize() {
                        var saved = StreamingPreferences.quickMenuGamepadCombo
                        currentIndex = 0
                        for (var i = 0; i < quickMenuComboModel.count; i++) {
                            if (quickMenuComboModel.get(i).val === saved) {
                                currentIndex = i
                                break
                            }
                        }
                    }

                    Component.onCompleted: {
                        reinitialize()
                        languageChanged.connect(reinitialize)
                    }

                    onActivated: {
                        StreamingPreferences.quickMenuGamepadCombo = quickMenuComboModel.get(currentIndex).val
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Which gamepad button combination opens the in-stream Quick Menu.") + "\n\n" +
                                  qsTr("On controllers with back paddles (Legion Go, Xbox Elite, …) the P1 paddle ALSO opens the menu while the default combo is selected — no setup needed. Picking any other combo takes full control.")
                }

                VbToggleRow {
                    id: swapFaceButtonsCheck
                    text: qsTr("Swap A/B and X/Y gamepad buttons")
                    checked: StreamingPreferences.swapFaceButtons
                    onCheckedChanged: {
                        StreamingPreferences.swapFaceButtons = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("This switches gamepads into a Nintendo-style button layout")
                }

                VbToggleRow {
                    id: singleControllerCheck
                    text: qsTr("Force gamepad #1 always connected")
                    checked: !StreamingPreferences.multiController
                    onCheckedChanged: {
                        StreamingPreferences.multiController = !checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Forces a single gamepad to always stay connected to the host, even if no gamepads are actually connected to this PC.") + " " +
                                  qsTr("Only enable this option when streaming a game that doesn't support gamepads being connected after startup.")
                }

                VbToggleRow {
                    id: gamepadMouseCheck
                    text: qsTr("Enable mouse control with gamepads by holding the 'Start' button")
                    checked: StreamingPreferences.gamepadMouse
                    onCheckedChanged: {
                        StreamingPreferences.gamepadMouse = checked
                    }
                }

                VbToggleRow {
                    id: backgroundGamepadCheck
                    text: qsTr("Process gamepad input when Couchmis is in the background")
                    visible: SystemProperties.hasDesktopEnvironment
                    checked: StreamingPreferences.backgroundGamepad
                    onCheckedChanged: {
                        StreamingPreferences.backgroundGamepad = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Allows Couchmis to capture gamepad inputs even if it's not the current window in focus")
                }

                VbToggleRow {
                    id: forwardMotionCheck
                    text: qsTr("Forward motion controls (gyro) — experimental")
                    checked: StreamingPreferences.forwardMotionControls
                    onCheckedChanged: {
                        StreamingPreferences.forwardMotionControls = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Experimental: detect this device's gyro/accelerometer for forwarding to the host (motion/gyro aim). Sensor forwarding is still in development; enabling this currently logs the detected sensors.")
                }

                VbToggleRow {
                    id: suppressRumbleCheck
                    text: qsTr("Disable controller rumble")
                    checked: StreamingPreferences.suppressControllerRumble
                    onCheckedChanged: {
                        StreamingPreferences.suppressControllerRumble = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Ignore rumble/force-feedback sent by the host. Useful to save battery on a handheld or if you find rumble distracting.")
                }
            }
        }

        // Restyled to the Video-page card pattern. Bindings unchanged.
        VbSettingsCard {
            id: advancedSettingsGroupBox
            visible: settingsPage.category === 5
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Advanced Settings")
                }

                VbToggleRow {
                    id: unlockBitrate
                    text: qsTr("Unlock bitrate limit (Experimental)")

                    checked: StreamingPreferences.unlockBitrate
                    onCheckedChanged: {
                        StreamingPreferences.unlockBitrate = checked
                        StreamingPreferences.bitrateKbps = Math.min(StreamingPreferences.bitrateKbps, slider.to)
                        slider.value = StreamingPreferences.bitrateKbps
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("This unlocks extremely high video bitrates for use with Sunshine hosts. It should only be used when streaming over an Ethernet LAN connection.")
                }

                // Vibemis: in-app update channel + manual check + one-tap install.
                // The checker follows StreamingPreferences.updateChannel; installUpdate()
                // swaps the running AppImage in place (falls back to the release page).
                Label {
                    width: parent.width
                    id: updateChannelTitle
                    text: qsTr("Software updates")
                    font.pixelSize: VbTokens.typeMeta
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    topPadding: VbTokens.space2
                }

                AutoResizingComboBox {
                    id: updateChannelComboBox
                    textRole: "text"
                    model: ListModel {
                        id: updateChannelListModel
                        ListElement {
                            text: qsTr("Stable (recommended)")
                            val: StreamingPreferences.UC_STABLE
                        }
                        ListElement {
                            text: qsTr("Release candidate (pre-stable)")
                            val: StreamingPreferences.UC_RC
                        }
                        ListElement {
                            text: qsTr("Beta (new features)")
                            val: StreamingPreferences.UC_BETA
                        }
                        ListElement {
                            text: qsTr("Alpha (test builds)")
                            val: StreamingPreferences.UC_ALPHA
                        }
                    }
                    Component.onCompleted: {
                        var saved = StreamingPreferences.updateChannel
                        currentIndex = 0
                        for (var i = 0; i < updateChannelListModel.count; i++) {
                            if (updateChannelListModel.get(i).val === saved) {
                                currentIndex = i
                                break
                            }
                        }
                    }
                    // ::onActivated only fires on human-driven index changes
                    onActivated: {
                        StreamingPreferences.updateChannel = updateChannelListModel.get(currentIndex).val
                        // Persist NOW, not when the page closes (BL-2698): the
                        // background checker and the next launch both read the
                        // saved channel, and an exit before the page closes used
                        // to revert a Beta -> Stable switch, so the next
                        // launch offered (and the toolbar installed) a beta.
                        StreamingPreferences.save()
                        // A previous check's result doesn't apply to the new channel;
                        // the checker drops its offer and updates statusMessage.
                        AutoUpdateChecker.channelChanged()
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("Which release channel updates come from. Stable is safest; Beta gets features as they ship; Alpha is per-feature test builds.")
                }

                Row {
                    spacing: VbTokens.space2

                    // All three buttons bind to AutoUpdateChecker's properties —
                    // no local state. Do NOT toggle `enabled` on the focused
                    // button — that drops activeFocus and the pane auto-scrolls
                    // to the top. Re-entry is guarded in C++ (one check / one
                    // install in flight at a time), so buttons stay enabled.
                    Button {
                        id: checkUpdatesButton
                        text: qsTr("Check for updates")
                        onClicked: {
                            AutoUpdateChecker.checkNow()
                        }
                    }

                    Button {
                        id: updateNowButton
                        text: qsTr("Update now")
                        visible: AutoUpdateChecker.canInstall
                        onClicked: {
                            AutoUpdateChecker.install()
                        }
                    }

                    Button {
                        id: viewReleaseButton
                        text: qsTr("View release")
                        visible: AutoUpdateChecker.offerAvailable
                                 && AutoUpdateChecker.releaseUrl !== ""
                                 && SystemProperties.hasBrowser
                        onClicked: {
                            if (AutoUpdateChecker.releaseUrl !== "") {
                                SystemProperties.openUrl(AutoUpdateChecker.releaseUrl)
                            }
                        }
                    }
                }

                // The checker's statusMessage carries everything this label used
                // to assemble by hand: current version at rest, check outcomes,
                // download progress and install errors.
                Label {
                    id: updateStatusLabel
                    width: parent.width
                    text: AutoUpdateChecker.statusMessage
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                }
            }
        }

        // Restyled to the Video-page card pattern. Bindings unchanged.
        VbSettingsCard {
            id: artemisSettingsGroupBox
            visible: settingsPage.category === 3
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space3

                VbSectionHeader {
                    text: qsTr("Couchmis Features")
                }

                ClipboardSettings {
                    id: clipboardSettings
                    width: parent.width
                }

                VbToggleRow {
                    id: preferTailscaleCheck
                    text: qsTr("Prefer Tailscale addresses for remote play")
                    checked: StreamingPreferences.preferTailscale
                    onCheckedChanged: {
                        StreamingPreferences.preferTailscale = checked
                    }

                    ToolTip.delay: 1000
                    ToolTip.timeout: 5000
                    ToolTip.visible: hovered
                    ToolTip.text: qsTr("When connecting to a host, try its Tailscale address (100.64.x.x or a *.ts.net MagicDNS name) before other addresses.") + "\n\n" +
                                  qsTr("Useful for remote play over your tailnet. Has no effect if the host has no Tailscale address.")
                }

                // Vibemis: in-app entry point to set up Tailscale for remote play. One click
                // opens the setup guide; the one-command script scripts/setup-tailscale.sh does the
                // install + login. Pair with Settings -> "Prefer Tailscale addresses".
                Label {
                    width: parent.width
                    text: qsTr("Remote play (stream from anywhere): set up Tailscale, then enable \"Prefer Tailscale addresses\" above.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    topPadding: VbTokens.space2
                }
                Row {
                    spacing: VbTokens.space2
                    Button {
                        text: qsTr("Set up Tailscale")
                        onClicked: SystemProperties.openUrl("https://tailscale.com/kb/installation")
                        visible: SystemProperties.hasBrowser
                    }
                    Button {
                        text: qsTr("One-command setup (guide)")
                        onClicked: SystemProperties.openUrl("https://github.com/Akhu/Couchmis/blob/steamdeck/scripts/setup-tailscale.sh")
                        visible: SystemProperties.hasBrowser
                    }
                    // Vibemis: check the tailnet status in-app (no terminal needed).
                    Button {
                        text: qsTr("Check status")
                        onClicked: tailscaleStatusLabel.text = SystemProperties.checkTailscaleStatus()
                    }
                }
                Label {
                    id: tailscaleStatusLabel
                    width: parent.width
                    text: ""
                    visible: text !== ""
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    topPadding: VbTokens.space1
                }
                Label {
                    width: parent.width
                    text: qsTr("Tip: on SteamOS, run scripts/setup-tailscale.sh for a one-command, no-sudo setup.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.ink2
                }

                // Note about Server Commands
                Label {
                    width: parent.width
                    text: qsTr("Server Commands are available during streaming sessions via the game menu when connected to Apollo / Vibepollo hosts.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.ink2
                    topPadding: VbTokens.space3
                }
            }
        }

        // Vibemis: read-only System Information panel. Surfaces the same environment facts the
        // headless `vibemis selftest` reports, so a human (or a bug report) can see version,
        // platform, and capability at a glance. Pure QML over the already-exposed SystemProperties.
        // Restyled to the Video-page card pattern. Bindings unchanged.
        VbSettingsCard {
            id: systemInfoGroupBox
            visible: settingsPage.category === 5
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space2

                VbSectionHeader {
                    text: qsTr("System Information")
                }

                Repeater {
                    width: parent.width
                    model: [
                        { k: qsTr("Couchmis version"), v: SystemProperties.versionString },
                        { k: qsTr("Architecture"),    v: SystemProperties.friendlyNativeArchName },
                        { k: qsTr("SteamOS / gamescope"), v: SystemProperties.isSteamDeck ? qsTr("Yes") : qsTr("No") },
                        { k: qsTr("Display server"),  v: SystemProperties.displayServer },
                        { k: qsTr("Hardware decode"), v: SystemProperties.hasHardwareAcceleration ? qsTr("Available") : qsTr("Not available") },
                        // These two report the DECODER, not the panel —
                        // 'HDR support: Yes' on an SDR device and 'Max resolution: 0×0' were
                        // both technically-true sentinels rendered misleadingly. supportsHdr =
                        // the decoder can decode HDR streams; maximumResolution 0×0 = the probe
                        // found no ceiling above 1080p (see the Video page NOTE).
                        { k: qsTr("Display resolution"), v: Screen.width + "×" + Screen.height },
                        { k: qsTr("HDR decode"),      v: SystemProperties.supportsHdr ? qsTr("Supported (stream decode)") : qsTr("No") },
                        { k: qsTr("Max decode resolution"),  v: (SystemProperties.maximumResolution.width > 0 && SystemProperties.maximumResolution.height > 0)
                                                                ? (SystemProperties.maximumResolution.width + "×" + SystemProperties.maximumResolution.height)
                                                                : qsTr("No limit found (above 1080p)") }
                    ]
                    delegate: RowLayout {
                        width: systemInfoGroupBox.availableWidth
                        spacing: VbTokens.space2
                        Label {
                            text: modelData.k
                            font.pixelSize: VbTokens.typeMeta
                            font.family: VbTokens.fontText
                            color: VbTokens.ink2
                            Layout.preferredWidth: VbTokens.px(320)
                        }
                        Label {
                            text: modelData.v
                            font.pixelSize: VbTokens.typeMeta
                            font.family: VbTokens.fontMono
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText
                        }
                    }
                }

                Label {
                    width: parent.width
                    text: qsTr("Useful when filing a bug report. The headless 'vibemis selftest' command reports the same kind of information for automated checks.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.ink2
                    topPadding: VbTokens.space2
                }
            }
        }

        // Restyled to the Video-page card pattern. Bindings unchanged.
        VbSettingsCard {
            id: aboutGroupBox
            visible: settingsPage.category === 5
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space2

                VbSectionHeader {
                    text: qsTr("About")
                }

                Label {
                    width: parent.width
                    text: qsTr("Couchmis %1").arg(SystemProperties.versionString)
                    font.pixelSize: VbTokens.typeMeta
                    font.bold: true
                    wrapMode: Text.Wrap
                }
                Label {
                    width: parent.width
                    text: qsTr("The actively maintained Apollo / Vibepollo game-streaming client for Windows, macOS, Linux and SteamOS.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.ink2
                }
                Label {
                    width: parent.width
                    text: "<a href=\"https://github.com/Akhu/Couchmis\">github.com/Akhu/Couchmis</a>"
                    onLinkActivated: SystemProperties.openUrl(link)
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.ink2
                }
            }
        }

        // Vibemis: Help & Links — quick access to docs/support. Only shown when a browser is
        // available (SystemProperties.hasBrowser). Uses Qt.openUrlExternally so it works in
        // Desktop Mode; in Game Mode the buttons simply do nothing if no browser is present.
        // Restyled to the Video-page card pattern. Bindings unchanged.
        VbSettingsCard {
            id: helpLinksGroupBox
            visible: SystemProperties.hasBrowser && settingsPage.category === 5
            width: (parent.width - (parent.leftPadding + parent.rightPadding))
            font.pixelSize: VbTokens.typeMeta

            Column {
                anchors.fill: parent
                spacing: VbTokens.space2

                VbSectionHeader {
                    text: qsTr("Help & Links")
                }

                Label {
                    width: parent.width
                    text: qsTr("These open in your browser.")
                    font.pixelSize: VbTokens.typeHelp
                    font.family: VbTokens.fontText
                    wrapMode: Text.Wrap
                    color: VbTokens.ink2
                }

                Button {
                    text: qsTr("Couchmis on GitHub")
                    onClicked: SystemProperties.openUrl("https://github.com/Akhu/Couchmis")
                }
                Button {
                    text: qsTr("Install guide (README)")
                    onClicked: SystemProperties.openUrl("https://github.com/Akhu/Couchmis#readme")
                }
                Button {
                    text: qsTr("Remote play over Tailscale — setup")
                    onClicked: SystemProperties.openUrl("https://tailscale.com/kb/installation")
                }
            }
        }
    }
    }

    // ---- Button hints. LB / RB (Q / E on a keyboard) switch category through the page-root
    // Keys handler above; B / Esc pop the view through the StackView's key handlers. "Change"
    // shows while a value that takes Left / Right (choice row, slider) holds focus. Each hint
    // is also clickable. ----
    readonly property var vbFocusItem: Window.activeFocusItem
    readonly property bool focusChangeable: vbFocusItem !== null && vbFocusItem !== undefined
                                            && vbFocusItem.vbChangeable === true

    VbHintBar {
        id: hintBar
        anchors.bottom: parent.bottom
        width: parent.width
        hints: (settingsPage.focusChangeable
                ? [ { btn: "dpad-h", label: qsTr("Change"),
                      action: function() {
                          var it = settingsPage.vbFocusItem
                          if (it && typeof it.step === "function") {
                              it.step(1, true)
                          }
                          else if (it && typeof it.increase === "function") {
                              it.increase()
                              it.moved()
                          }
                      } } ]
                : []).concat([
            { btn: "lb", label: "",
              action: function() { settingsPage.focusCategoryRow(Math.max(0, settingsPage.category - 1)) } },
            { btn: "rb", label: qsTr("Category"),
              action: function() { settingsPage.focusCategoryRow(Math.min(sidebarRepeater.count - 1, settingsPage.category + 1)) } },
            { btn: "east", label: qsTr("Back"), action: function() { window.goBack() } }
        ])
    }
}
