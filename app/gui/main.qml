import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.3
import QtQuick.Window 2.2
import QtQuick.Controls.Material 2.2
import QtQuick.Shapes 1.15
import Vibemis.Redesign 1.0

import ComputerManager 1.0
import AutoUpdateChecker 1.0
import StreamingPreferences 1.0
import SystemProperties 1.0
import SdlGamepadKeyNavigation 1.0
import UiSoundManager 1.0
import Theme 1.0

ApplicationWindow {
    title: "Couchmis"
    property bool pollingActive: false

    // Set by SettingsView to force the back operation to pop all
    // pages except the initial view. This is required when doing
    // a retranslate() because AppView breaks for some reason.
    property bool clearOnBack: false

    id: window
    width: 1280
    // 600 was an absurdly short default that squished the app grid on first paint even
    // on a desktop; 720 is a saner minimum. Handhelds fill the screen (see Component.onCompleted).
    height: 720

    // The ground shows through while screens cross-fade on push / pop: keep it the theme ground.
    background: Rectangle { color: VbTokens.ground }

    // ---- Header pieces (used by the global toolbar below) ----

    // A stroked line icon from an SVG path (24-unit artwork unless viewBox says otherwise),
    // recoloured through `color` so it follows the theme and the inverse focus.
    component LineIcon: Item {
        id: lineIcon
        property string path: ""
        property color color: VbTokens.ink
        property real viewBox: 24
        property real strokeWidth: 2
        property int size: 24
        implicitWidth: size
        implicitHeight: size
        Shape {
            width: lineIcon.viewBox
            height: lineIcon.viewBox
            scale: lineIcon.size / lineIcon.viewBox
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: lineIcon.color
                strokeWidth: lineIcon.strokeWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: lineIcon.path }
            }
        }
    }

    // Quiet header button: no fill at rest, an icon (and optional label) in ink2. Focused, it turns
    // into the inverse of the ground with a ring outside a gap and a small lift, like every tile.
    // Its size is capped so button + ring + lift always fit the constant 84 px toolbar.
    component HeaderButton: NavigableToolButton {
        id: hb
        property string iconPath: ""
        property string label: ""
        property real maxLabelWidth: 600
        readonly property int ringOut: VbTokens.focusRingGap + VbTokens.focusRingWidth
        readonly property int box: Math.max(36, Math.min(VbTokens.px(56), 78 - 2 * ringOut))
        readonly property color fg: activeFocus ? VbTokens.focusInk : (hovered ? VbTokens.ink : VbTokens.ink2)

        implicitHeight: box
        implicitWidth: label !== "" ? hbRow.implicitWidth + box * 0.6 : box
        Layout.maximumWidth: implicitWidth

        scale: activeFocus ? VbTokens.focusLift : 1.0
        Behavior on scale { NumberAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }

        background: Item {
            Rectangle {
                anchors.fill: parent
                anchors.margins: -hb.ringOut
                radius: height / 2
                color: "transparent"
                border.width: VbTokens.focusRingWidth
                border.color: VbTokens.focusBg
                antialiasing: true
                opacity: hb.activeFocus ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
            }
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                antialiasing: true
                color: hb.activeFocus ? VbTokens.focusBg : (hb.hovered ? VbTokens.surface : "transparent")
                Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
            }
        }

        contentItem: Item {
            Row {
                id: hbRow
                anchors.centerIn: parent
                spacing: VbTokens.px(10)
                LineIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: hb.iconPath !== ""
                    path: hb.iconPath
                    color: hb.fg
                    size: Math.round(hb.box * 0.5)
                }
                Text {
                    id: hbLabel
                    anchors.verticalCenter: parent.verticalCenter
                    visible: hb.label !== ""
                    width: Math.min(implicitWidth, Math.max(0, hb.maxLabelWidth))
                    text: hb.label
                    color: hb.fg
                    font.family: VbTokens.fontText
                    font.pixelSize: Math.min(VbTokens.typeRow, Math.round(hb.box * 0.6))
                    elide: Text.ElideRight
                }
            }
        }
    }

    // Single launcher-wide choke point for the focus-move tick — every
    // d-pad/stick/arrow/Tab move lands here as an activeFocusItem change
    // (SdlGamepadKeyNavigation already translates gamepad input to key events).
    // Null transitions are window activation / view teardown, not navigation,
    // so both endpoints must be real items before the tick plays.
    property Item vbPreviousFocusItem: null

    // Every token size is authored for 1080p and follows the window height.
    Binding {
        target: VbTokens
        property: "viewportHeight"
        value: window.height
    }
    onActiveFocusItemChanged: {
        if (activeFocusItem && vbPreviousFocusItem) {
            UiSoundManager.focusMoved()
        }
        vbPreviousFocusItem = activeFocusItem
    }

    // This function runs prior to creation of the initial StackView item
    function doEarlyInit() {
        // Override the background color to Material 2 colors for Qt 6.5+
        // in order to improve contrast between GFE's placeholder box art
        // and the background of the app grid.
        if (SystemProperties.usesMaterial3Theme) {
            Material.background = Qt.binding(function() { return Theme.background })
        }

        // Bridge the Material style to the Vibemis design tokens so the
        // Material-styled pages (Computers grid, App grid, dialogs) share the same
        // accent/background system as the token-native pages. See docs/DESIGN_SYSTEM.md.
        // TV redesign: Material follows the Couchmis theme (Settings > Interface > Theme).
        Material.theme = Qt.binding(function() { return VbTokens.light ? Material.Light : Material.Dark })
        Material.accent = Qt.binding(function() { return Theme.accent })

        SdlGamepadKeyNavigation.enable()
    }

    Component.onCompleted: {
        // Show the window according to the user's preferences
        if (StreamingPreferences.placeOnTV(window)) {
            window.showFullScreen()
        } else if (SystemProperties.hasDesktopEnvironment) {
            if (StreamingPreferences.uiDisplayMode == StreamingPreferences.UI_MAXIMIZED) {
                window.showMaximized()
            }
            else if (StreamingPreferences.uiDisplayMode == StreamingPreferences.UI_FULLSCREEN) {
                window.showFullScreen()
            }
            // On a SteamOS handheld in Desktop Mode, the default "windowed" mode opened a
            // tiny 1280x720 window on the 1920x1200 panel ("resolution never fills the screen", and
            // the app grid looked squished). Fill the screen there. Explicit Maximized/Fullscreen
            // above still win; only the windowed DEFAULT is upgraded, and only on handhelds.
            else if (SystemProperties.isSteamDeck) {
                window.showMaximized()
            }
            else {
                window.show()
            }
        } else {
            window.showFullScreen()
        }

        // Display any modal dialogs for configuration warnings
        if (SystemProperties.isWow64) {
            wow64Dialog.open()
        }
        else if (!SystemProperties.hasHardwareAcceleration && StreamingPreferences.videoDecoderSelection !== StreamingPreferences.VDS_FORCE_SOFTWARE) {
            if (SystemProperties.isRunningXWayland) {
                xWaylandDialog.open()
            }
            else {
                noHwDecoderDialog.open()
            }
        }

        if (SystemProperties.unmappedGamepads) {
            unmappedGamepadDialog.unmappedGamepads = SystemProperties.unmappedGamepads
            unmappedGamepadDialog.open()
        }
    }
  
    // It would be better to use TextMetrics here, but it always lays out
    // the text slightly more compactly than real Text does in ToolTip,
    // causing unexpected line breaks to be inserted
    Text {
        id: tooltipTextLayoutHelper
        visible: false
        font: ToolTip.toolTip.font
        text: ToolTip.toolTip.text
    }

    // This configures the maximum width of the singleton attached QML ToolTip. If left unconstrained,
    // it will never insert a line break and just extend on forever.
    // Note: ToolTip must be attached to an Item, not ApplicationWindow
    Item {
        id: tooltipHelper
        ToolTip.toolTip.contentWidth: Math.min(tooltipTextLayoutHelper.width, 400)
    }

    function goBack() {
        if (clearOnBack) {
            // Pop all items except the first one
            stackView.pop(null)
            clearOnBack = false
        }
        else {
            stackView.pop()
        }
    }

    StackView {
        id: stackView
        anchors.fill: parent
        focus: true

        Component.onCompleted: {
            // Perform our early initialization before constructing
            // the initial view and pushing it to the StackView
            doEarlyInit()
            push(initialView)
        }

        onCurrentItemChanged: {
            // Ensure focus travels to the next view when going back
            if (currentItem) {
                currentItem.forceActiveFocus()
            }
        }

        Keys.onEscapePressed: {
            if (depth > 1) {
                goBack()
            }
            else {
                quitConfirmationDialog.open()
            }
        }

        Keys.onBackPressed: {
            if (depth > 1) {
                goBack()
            }
            else {
                quitConfirmationDialog.open()
            }
        }

        Keys.onMenuPressed: {
            settingsButton.clicked()
        }

        // This is a keypress we've reserved for letting the
        // SdlGamepadKeyNavigation object tell us to show settings
        // when Menu is consumed by a focused control.
        Keys.onHangupPressed: {
            settingsButton.clicked()
        }

        // Screen push / pop: the new screen slides in from 6 % of the width while fading in, the
        // old one slides 6 % the other way while fading out. 240 ms OutQuint (motionPush); a zero
        // duration (reduced motion) just cuts. Animators run on the render thread.
        pushEnter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: stackView.width * 0.06; to: 0; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
            }
        }
        pushExit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: 0; to: -stackView.width * 0.06; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
            }
        }
        popEnter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: -stackView.width * 0.06; to: 0; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
            }
        }
        popExit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: 0; to: stackView.width * 0.06; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
            }
        }
        replaceEnter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: stackView.width * 0.06; to: 0; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
            }
        }
        replaceExit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "x"; from: 0; to: -stackView.width * 0.06; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: VbTokens.motionPush; easing.type: VbTokens.easeOutStrong }
            }
        }
    }

    // This timer keeps us polling for 5 minutes of inactivity
    // to allow the user to work with Moonlight on a second display
    // while dealing with configuration issues. This will ensure
    // machines come online even if the input focus isn't on Moonlight.
    Timer {
        id: inactivityTimer
        interval: 5 * 60000
        onTriggered: {
            if (!active && pollingActive) {
                ComputerManager.stopPollingAsync()
                pollingActive = false
            }
        }
    }

    onVisibleChanged: {
        // When we become invisible while streaming is going on,
        // stop polling immediately.
        if (!visible) {
            inactivityTimer.stop()

            if (pollingActive) {
                ComputerManager.stopPollingAsync()
                pollingActive = false
            }
        }
        else if (active) {
            // When we become visible and active again, start polling
            inactivityTimer.stop()

            // Restart polling if it was stopped
            if (!pollingActive) {
                ComputerManager.startPolling()
                pollingActive = true
            }
        }

        // Poll for gamepad input only when the window is in focus
        SdlGamepadKeyNavigation.notifyWindowFocus(visible && active)
    }

    onActiveChanged: {
        if (active) {
            // Stop the inactivity timer
            inactivityTimer.stop()

            // Restart polling if it was stopped
            if (!pollingActive) {
                ComputerManager.startPolling()
                pollingActive = true
            }
        }
        else {
            // Start the inactivity timer to stop polling
            // if focus does not return within a few minutes.
            inactivityTimer.restart()
        }

        // Poll for gamepad input only when the window is in focus
        SdlGamepadKeyNavigation.notifyWindowFocus(visible && active)
    }

    // Workaround for lack of instanceof in Qt 5.9.
    //
    // Based on https://stackoverflow.com/questions/13923794/how-to-do-a-is-a-typeof-or-instanceof-in-qml
    function qmltypeof(obj, className) { // QtObject, string -> bool
        // className plus "(" is the class instance without modification
        // className plus "_QML" is the class instance with user-defined properties
        if (!obj) return false;   // currentItem is null during the first frame at startup
        var str = obj.toString();
        return str.startsWith(className + "(") || str.startsWith(className + "_QML");
    }

    function navigateTo(url, objectType)
    {
        var existingItem = stackView.find(function(item, index) {
            return qmltypeof(item, objectType)
        })

        if (existingItem !== null) {
            // Pop to the existing item
            stackView.pop(existingItem)
        }
        else {
            // Create a new item
            stackView.push(url)
        }
    }

    header: ToolBar {
        id: toolBar
        // BLACK-SCREEN SAFETY — read before touching the height.
        // The global ApplicationWindow toolbar is ALWAYS PRESENT at a CONSTANT 84 px and IS the
        // per-screen header. It must never collapse to 0, hide, or change height at startup: resizing
        // the window's content during Vulkan swapchain creation under gamescope ("Destroying swapchain:
        // (nil)") black-screens the app (verified on device: 0.25.1 with the toolbar PRESENT rendered
        // clean; 0.25.0 + 0.26.0 with it collapsed went black). That is also why the height is a
        // literal and NOT bound to VbTokens.px() / the window size / the interface size: any of those
        // can change during the first frames. The contents scale; the bar does not.
        // (The streaming segues still toggle `toolBar.visible` themselves, after the window is stable.)
        //
        // Contents: Hosts shows the couch mark + "couchmis" on the left; every other screen shows a
        // back crumb (chevron + where you are, e.g. the host name on Apps). The clock sits on the
        // right after a few quiet icon buttons. Same ground as the screens, no divider.
        readonly property bool onPcView: qmltypeof(stackView.currentItem, "PcView")
        readonly property bool onSettings: qmltypeof(stackView.currentItem, "SettingsView")
        readonly property bool onHelp: qmltypeof(stackView.currentItem, "VbHelpView")
        readonly property bool onAppView: qmltypeof(stackView.currentItem, "AppView")
        readonly property string crumbText: onSettings ? ""
                                          : onHelp ? qsTr("Help")
                                          : (stackView.currentItem ? stackView.currentItem.objectName : "")
        height: 84
        visible: true
        padding: 0
        anchors.topMargin: 0
        anchors.bottomMargin: 0

        // "Back needs two presses" fix: the toolbar lives in the
        // window HEADER — outside the StackView — so when focus sits on a toolbar button
        // (e.g. after d-pad Up from a grid), Ⓑ/Esc bubbled up the header chain and never
        // reached stackView's back handlers; the press was silently lost and only a second
        // press (after focus fell back into the page) worked. Mirror the back handling here.
        Keys.onEscapePressed: {
            if (stackView.depth > 1) {
                goBack()
            }
            else {
                quitConfirmationDialog.open()
            }
        }
        Keys.onBackPressed: {
            if (stackView.depth > 1) {
                goBack()
            }
            else {
                quitConfirmationDialog.open()
            }
        }

        background: Rectangle {
            color: VbTokens.ground
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: VbTokens.safeX
            anchors.rightMargin: VbTokens.safeX
            spacing: VbTokens.px(16)

            // Hosts: couch mark + wordmark.
            Row {
                visible: toolBar.onPcView
                Layout.alignment: Qt.AlignVCenter
                spacing: VbTokens.px(14)
                LineIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    viewBox: 32
                    strokeWidth: 2.4
                    size: VbTokens.px(34)
                    color: VbTokens.ink
                    path: "M6 17v-4a3 3 0 0 1 3 -3h14a3 3 0 0 1 3 3v4 M4 17a2 2 0 0 1 4 0v3h16v-3a2 2 0 0 1 4 0v6H4z M7 23v2.5 M25 23v2.5"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "couchmis"
                    color: VbTokens.ink
                    font.family: VbTokens.fontText
                    font.weight: Font.DemiBold
                    font.pixelSize: VbTokens.px(30)
                    font.letterSpacing: -0.02 * VbTokens.px(30)
                }
            }

            // Every other screen: back crumb. Chevron + where you are; activates Back.
            HeaderButton {
                id: backButton
                // Only make the button visible if the user has navigated somewhere.
                visible: stackView.depth > 1
                iconPath: "M15 5l-7 7 7 7"
                label: toolBar.crumbText
                maxLabelWidth: toolBar.width * 0.45
                // Sits on the safe margin like a title; the pill only shows on hover / focus.
                Layout.leftMargin: -Math.round(box * 0.3)

                onClicked: goBack()

                Keys.onDownPressed: {
                    stackView.currentItem.forceActiveFocus(Qt.TabFocus)
                }
            }

            Item { Layout.fillWidth: true }

            // Settings: the version, quietly.
            Text {
                id: versionLabel
                visible: toolBar.onSettings
                Layout.alignment: Qt.AlignVCenter
                Layout.rightMargin: VbTokens.px(8)
                text: qsTr("Version %1").arg(SystemProperties.versionString)
                color: VbTokens.ink2
                font.family: VbTokens.fontText
                font.pixelSize: VbTokens.typeMeta
            }

            HeaderButton {
                id: discordButton
                visible: false // Temporarily disabled for Vibemis

                ToolTip.delay: 1000
                ToolTip.timeout: 3000
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Join our community on Discord")

                // TODO need to make sure browser is brought to foreground.
                onClicked: SystemProperties.openUrl("https://moonlight-stream.org/discord");

                Keys.onDownPressed: {
                    stackView.currentItem.forceActiveFocus(Qt.TabFocus)
                }
            }

            // Refresh (re-poll hosts on Hosts / reload the app list on Apps).
            HeaderButton {
                id: refreshButton
                visible: toolBar.onPcView || toolBar.onAppView
                iconPath: "M21 12a9 9 0 1 1 -9 -9c2.52 0 4.93 1 6.74 2.74L21 8 M21 3v5h-5"
                ToolTip.delay: 1000
                ToolTip.timeout: 3000
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Refresh")
                onClicked: {
                    if (stackView.currentItem && stackView.currentItem.refreshView)
                        stackView.currentItem.refreshView()
                }
                Keys.onDownPressed: {
                    stackView.currentItem.forceActiveFocus(Qt.TabFocus)
                }
            }

            HeaderButton {
                id: updateButton
                iconPath: "M12 4v11 M7 10l5 5l5 -5 M5 20h14"

                ToolTip.delay: 1000
                ToolTip.timeout: 3000
                ToolTip.visible: hovered || visible
                // AutoUpdateChecker is the single source of truth for update
                // state — this button only binds to it. installing/canInstall
                // flip via stateChanged, so the tooltip tracks the download and
                // an install failure falls back to the release page on its own.
                ToolTip.text: AutoUpdateChecker.installing
                              ? qsTr("Downloading update…")
                              : qsTr("Update available for Couchmis: Version %1 — tap to install").arg(AutoUpdateChecker.availableVersion)

                // Strictly-newer builds only (a channel-switch downgrade offer
                // lives in Settings, not on the toolbar).
                visible: AutoUpdateChecker.updateAvailable

                onClicked: {
                    // The updater ALWAYS installs in place (download the new AppImage,
                    // swap it over the running one, relaunch). It must never bounce the
                    // user out to github.com — a handheld in Game Mode has nowhere good
                    // to put a browser, and "update" that opens a web page isn't an
                    // update (BL-2438/BL-2439, maintainer directive). If installing genuinely
                    // isn't possible the button re-checks; the reason surfaces in
                    // Settings → Software updates.
                    if (AutoUpdateChecker.canInstall) {
                        AutoUpdateChecker.install()
                    }
                    else if (!AutoUpdateChecker.installing) {
                        AutoUpdateChecker.checkNow()
                    }
                }

                Component.onCompleted: {
                    AutoUpdateChecker.start()
                }

                Keys.onDownPressed: {
                    stackView.currentItem.forceActiveFocus(Qt.TabFocus)
                }
            }

            HeaderButton {
                id: helpButton
                visible: SystemProperties.hasBrowser
                iconPath: "M12 21.5a9.5 9.5 0 1 0 0 -19a9.5 9.5 0 1 0 0 19z M9.3 9.3a2.8 2.8 0 1 1 4 2.5c-.8 .4 -1.3 1 -1.3 1.9v.4 M12 17v.4"

                ToolTip.delay: 1000
                ToolTip.timeout: 3000
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Help") + (helpShortcut.nativeText ? (" ("+helpShortcut.nativeText+")") : "")

                Shortcut {
                    id: helpShortcut
                    sequence: StandardKey.HelpContents
                    onActivated: helpButton.clicked()
                }

                // Push the in-app Help screen (falls back to the repo URL if it can't load).
                onClicked: {
                    var comp = Qt.createComponent("qrc:/gui/VbHelpView.qml")
                    if (comp.status === Component.Ready) {
                        stackView.push(comp)
                    } else {
                        SystemProperties.openUrl("https://github.com/Akhu/Couchmis")
                    }
                }

                Keys.onDownPressed: {
                    stackView.currentItem.forceActiveFocus(Qt.TabFocus)
                }
            }

            HeaderButton {
                // TODO: Implement gamepad mapping then unhide this button
                visible: false

                ToolTip.delay: 1000
                ToolTip.timeout: 3000
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Gamepad Mapper")

                onClicked: navigateTo("qrc:/gui/GamepadMapper.qml", "GamepadMapper")

                Keys.onDownPressed: {
                    stackView.currentItem.forceActiveFocus(Qt.TabFocus)
                }
            }

            HeaderButton {
                id: settingsButton
                iconPath: "M18.5 12a6.5 6.5 0 1 1 -13 0a6.5 6.5 0 1 1 13 0z M14.5 12a2.5 2.5 0 1 1 -5 0a2.5 2.5 0 1 1 5 0z M12 5.5v-3 M12 18.5v3 M5.5 12h-3 M18.5 12h3 M16.6 7.4l2.1 -2.1 M7.4 7.4l-2.1 -2.1 M16.6 16.6l2.1 2.1 M7.4 16.6l-2.1 2.1"

                onClicked: navigateTo("qrc:/gui/SettingsView.qml", "SettingsView")

                Keys.onDownPressed: {
                    stackView.currentItem.forceActiveFocus(Qt.TabFocus)
                }

                Shortcut {
                    id: settingsShortcut
                    sequence: StandardKey.Preferences
                    onActivated: settingsButton.clicked()
                }

                ToolTip.delay: 1000
                ToolTip.timeout: 3000
                ToolTip.visible: hovered
                ToolTip.text: qsTr("Settings") + (settingsShortcut.nativeText ? (" ("+settingsShortcut.nativeText+")") : "")
            }

            // Clock, far right.
            Text {
                id: clockLabel
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: VbTokens.px(16)
                color: VbTokens.ink2
                font.family: VbTokens.fontMono
                font.pixelSize: VbTokens.typeRow
                text: ""

                Timer {
                    interval: 1000
                    repeat: true
                    triggeredOnStart: true
                    running: window.visible && toolBar.visible
                    onTriggered: clockLabel.text = Qt.formatTime(new Date(), "HH:mm")
                }
            }
        }
    }

    ErrorMessageDialog {
        id: noHwDecoderDialog
        text: qsTr("No functioning hardware accelerated video decoder was detected by Couchmis. " +
                   "Your streaming performance may be severely degraded in this configuration.")
        helpText: qsTr("Click the Help button for more information on solving this problem.")
        helpUrl: "https://github.com/Akhu/Couchmis"
    }

    ErrorMessageDialog {
        id: xWaylandDialog
        text: qsTr("Hardware acceleration doesn't work on XWayland. Continuing on XWayland may result in poor streaming performance. " +
                   "Try running with QT_QPA_PLATFORM=wayland or switch to X11.")
        helpText: qsTr("Click the Help button for more information.")
        helpUrl: "https://github.com/Akhu/Couchmis"
    }

    NavigableMessageDialog {
        id: wow64Dialog
        standardButtons: Dialog.Ok | Dialog.Cancel
        text: qsTr("This version of Couchmis isn't optimized for your PC. Please download the '%1' version of Couchmis for the best streaming performance.").arg(SystemProperties.friendlyNativeArchName)
        onAccepted: {
            SystemProperties.openUrl("https://github.com/Akhu/Couchmis/releases");
        }
    }

    ErrorMessageDialog {
        id: unmappedGamepadDialog
        property string unmappedGamepads : ""
        text: qsTr("Couchmis detected gamepads without a mapping:") + "\n" + unmappedGamepads
        helpTextSeparator: "\n\n"
        helpText: qsTr("Click the Help button for information on how to map your gamepads.")
        helpUrl: "https://github.com/Akhu/Couchmis"
    }

    // This dialog appears when quitting via keyboard or gamepad button
    NavigableMessageDialog {
        id: quitConfirmationDialog
        standardButtons: Dialog.Yes | Dialog.No
        text: qsTr("Are you sure you want to quit?")
        // For keyboard/gamepad navigation
        onAccepted: Qt.quit()
    }

    // Vibemis: one-time welcome sheet with key SteamOS / handheld onboarding tips.
    // Redesign (test132): the former stock NavigableMessageDialog is now a token-styled
    // first-run sheet (VbWelcomeSheet.qml) on the redesign visual language. Self-contained:
    // it opens from its own Component.onCompleted and persists StreamingPreferences.seenWelcomeHint
    // via markSeen(), so it shows exactly once and does not affect the main startup logic. This
    // component is hosted here (a scope that is never destroyed) so the dialog stays valid.
    VbWelcomeSheet {
        id: welcomeDialog
    }

    // HACK: This belongs in StreamSegue but keeping a dialog around after the parent
    // dies can trigger bugs in Qt 5.12 that cause the app to crash. For now, we will
    // host this dialog in a QML component that is never destroyed.
    //
    // To repro: Start a stream, cut the network connection to trigger the "Connection
    // terminated" dialog, wait until the app grid times out back to the PC grid, then
    // try to dismiss the dialog.
    ErrorMessageDialog {
        id: streamSegueErrorDialog

        property bool quitAfter: false

        onClosed: {
            if (quitAfter) {
                Qt.quit()
            }

            // StreamSegue assumes its dialog will be re-created each time we
            // start streaming, so fake it by wiping out the text each time.
            text = ""
        }
    }

    NavigableDialog {
        // Redesign: Add-PC dialog restyled on the VbTokens system.
        // Wiring unchanged — accept still calls ComputerManager.addNewHostManually().
        id: addPcDialog
        property string label: qsTr("Enter the IP address of your host PC:")

        // Custom Ⓐ Connect / Ⓑ Cancel pill buttons live in the content (per the design) — no stock
        // DialogButtonBox. A = Return (accepted by the field / Connect button), B = Esc (closePolicy).
        standardButtons: Dialog.NoButton
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        implicitWidth: Math.min(window.width - 2 * VbTokens.safeX, VbTokens.px(880))
        padding: VbTokens.px(56)

        background: Rectangle {
            color: VbTokens.surface
            radius: VbTokens.radiusTile
        }

        onOpened: {
            // Force keyboard focus on the textbox so keyboard navigation works
            editText.forceActiveFocus()
        }

        onClosed: {
            editText.clear()
        }

        onAccepted: {
            if (editText.text) {
                ComputerManager.addNewHostManually(editText.text.trim())
            }
        }

        ColumnLayout {
            spacing: VbTokens.px(32)
            width: parent ? parent.width : VbTokens.px(760)

            Label {
                text: qsTr("Add host")
                font.family: VbTokens.fontTitle
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                font.pixelSize: VbTokens.typePoster + VbTokens.px(8)
                font.letterSpacing: VbTokens.tight(VbTokens.typePoster + VbTokens.px(8))
                color: VbTokens.ink
            }

            // Address field: a quiet surface2 box; focused, it gets the focus ring outside a gap.
            Item {
                Layout.fillWidth: true
                implicitHeight: VbTokens.px(84)
                Rectangle {
                    readonly property int out: VbTokens.focusRingGap + VbTokens.focusRingWidth
                    anchors.fill: parent
                    anchors.margins: -out
                    radius: VbTokens.radiusRow + out
                    color: "transparent"
                    border.width: VbTokens.focusRingWidth
                    border.color: VbTokens.focusBg
                    antialiasing: true
                    visible: editText.activeFocus
                }
                Rectangle {
                    anchors.fill: parent
                    radius: VbTokens.radiusRow
                    color: VbTokens.surface2
                }
                TextField {
                    id: editText
                    anchors.fill: parent
                    anchors.leftMargin: VbTokens.px(28)
                    anchors.rightMargin: VbTokens.px(28)
                    verticalAlignment: TextInput.AlignVCenter
                    focus: true
                    // Material's placeholderText renders as a FLOATING label that rises to the
                    // control's top edge on focus and clips into the custom frame. Use a plain
                    // in-field hint instead.
                    color: VbTokens.ink
                    font.family: VbTokens.fontMono
                    font.pixelSize: VbTokens.typeRow
                    background: Item {}   // the surrounding Rectangle is the visual frame
                    Keys.onReturnPressed: addPcDialog.accept()
                    Keys.onEnterPressed: addPcDialog.accept()

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        visible: editText.text.length === 0
                        text: "192.168.1.42"
                        color: VbTokens.ink3
                        font.family: VbTokens.fontMono
                        font.pixelSize: VbTokens.typeRow
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                font.family: VbTokens.fontText
                font.pixelSize: VbTokens.typeHelp
                lineHeight: 1.3
                color: VbTokens.ink2
                text: qsTr("IP address or host name. Across networks, use the host's Tailscale address (100.x.x.x) or MagicDNS name.")
            }

            // ---- Footer: B Cancel · A Add, glyph then verb, right-aligned ----
            RowLayout {
                Layout.fillWidth: true
                spacing: VbTokens.px(16)
                Item { Layout.fillWidth: true }   // right-align the buttons

                Button {
                    id: cancelBtn
                    implicitHeight: VbTokens.px(72)
                    leftPadding: VbTokens.px(20); rightPadding: VbTokens.px(28)
                    focusPolicy: Qt.TabFocus
                    background: Rectangle {
                        radius: height / 2
                        color: cancelBtn.activeFocus ? VbTokens.focusBg
                             : (cancelBtn.hovered ? VbTokens.surface2 : "transparent")
                    }
                    contentItem: Row {
                        spacing: VbTokens.px(14)
                        VbGlyph {
                            anchors.verticalCenter: parent.verticalCenter
                            btn: "east"
                            size: VbTokens.px(44)
                            inverted: cancelBtn.activeFocus
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Cancel")
                            font.family: VbTokens.fontTitle
                            font.weight: Font.DemiBold
                            font.capitalization: Font.AllUppercase
                            font.pixelSize: VbTokens.typeHint
                            color: cancelBtn.activeFocus ? VbTokens.focusInk : VbTokens.ink2
                        }
                    }
                    onClicked: addPcDialog.reject()
                }

                Button {
                    id: connectBtn
                    implicitHeight: VbTokens.px(72)
                    leftPadding: VbTokens.px(20); rightPadding: VbTokens.px(28)
                    focusPolicy: Qt.TabFocus
                    background: Rectangle {
                        radius: height / 2
                        color: connectBtn.activeFocus ? VbTokens.focusBg
                             : (connectBtn.hovered ? VbTokens.surface2 : "transparent")
                    }
                    contentItem: Row {
                        spacing: VbTokens.px(14)
                        VbGlyph {
                            anchors.verticalCenter: parent.verticalCenter
                            btn: "south"
                            size: VbTokens.px(44)
                            inverted: connectBtn.activeFocus
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Add")
                            font.family: VbTokens.fontTitle
                            font.weight: Font.DemiBold
                            font.capitalization: Font.AllUppercase
                            font.pixelSize: VbTokens.typeHint
                            color: connectBtn.activeFocus ? VbTokens.focusInk : VbTokens.ink
                        }
                    }
                    onClicked: addPcDialog.accept()
                }
            }
        }
    }
}
