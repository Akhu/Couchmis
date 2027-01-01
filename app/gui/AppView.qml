import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Effects

import Vibemis.Redesign 1.0
import AppModel 1.0
import AppProfileManager 1.0
import ComputerManager 1.0
import UiSoundManager 1.0

// Apps on a host (TV redesign, "Apps on a host" frame of the design canvas).
//
// Top to bottom, left edge at safeX: free space, then a hero for the focused app (its name in
// big condensed caps, "● Running" when it is, and the actions for THAT app as button hints),
// then one row of 2:3 posters that runs off the right edge and scrolls sideways, then the
// screen hints (Hosts, Settings). The global header (main.qml) shows "‹ <host>" and the clock,
// reading objectName / hostOnline / hostType / hostTransport from this item.
FocusScope {
    id: appView

    property int computerIndex
    property AppModel appModel : createModel()
    property bool activated
    property bool showHiddenGames
    property bool showGames
    // Passed by PcView when this view is pushed; read by the global header in main.qml.
    property bool hostOnline: true
    property string hostType: ""
    property string hostTransport: ""

    // Focused poster: ring + lift. Larger than the 4 % tile lift: posters are small.
    readonly property real posterLift: 1.06
    // The ring stays on the poster while its options menu is open.
    readonly property bool ringShown: appList.activeFocus
                                      || (appList.currentItem !== null && appList.currentItem.menuOpen)

    focus: true
    activeFocusOnTab: true

    // Ⓨ quits the in-progress session from anywhere in the row (same confirmation as
    // "Quit game"; never quits silently). Key events bubble up from the focused poster.
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Yellow) {
            if (appModel.getRunningAppId() !== 0) {
                quitAppDialog.appName = appModel.getRunningAppName()
                quitAppDialog.segueToStream = false
                quitAppDialog.open()
            }
            event.accepted = true
        }
    }

    // The poll-delta path misses running-state changes the launch/quit flow already wrote to
    // NvComputer (no diff -> no computerStateChanged -> stale running dot). Resync explicitly
    // while this view is live; resyncRunningState() is a no-op when nothing changed.
    Timer {
        interval: 3000
        repeat: true
        running: appView.activated
        onTriggered: appModel.resyncRunningState()
    }

    // Called by the global header's Refresh button (main.qml): reload the host's app list.
    function refreshView() {
        appModel.initialize(ComputerManager, computerIndex, showHiddenGames)
    }

    function computerLost()
    {
        // Go back to the PC view on PC loss
        stackView.pop()
    }

    function createModel()
    {
        var model = Qt.createQmlObject('import AppModel 1.0; AppModel {}', parent, '')
        model.initialize(ComputerManager, computerIndex, showHiddenGames)
        return model
    }

    // ---- Actions on the focused app (hero hints, mouse) ----
    function launchCurrent() {
        if (appList.currentItem) appList.currentItem.launchOrResumeSelectedApp(true)
    }
    function quitCurrent() {
        if (appList.currentItem) appList.currentItem.doQuitGame()
    }
    function openCurrentOptions() {
        if (appList.currentItem) appList.currentItem.openOptions()
    }

    // Up from the row: hand focus to the header. The poster's chain-previous is another poster
    // or an ancestor focus scope (which would just re-descend into the row), so walk the chain
    // past everything inside this view and past its ancestors to the first outside item.
    function focusHeader(from) {
        var prev = from.nextItemInFocusChain(false)
        var guard = 0
        while (prev && prev !== from && guard++ < 512) {
            if (!insideOrAncestor(prev)) {
                prev.forceActiveFocus(Qt.TabFocusReason)
                return
            }
            prev = prev.nextItemInFocusChain(false)
        }
    }
    function insideOrAncestor(item) {
        for (var p = item; p; p = p.parent) {
            if (p === appView) return true
        }
        for (var q = appView.parent; q; q = q.parent) {
            if (q === item) return true
        }
        return false
    }

    // Stable muted tone per app for posters without box art (dark enough for #F3F1EC text).
    function toneFor(name) {
        var h = 0
        var s = name || ""
        for (var i = 0; i < s.length; i++) {
            h = ((h * 31) + s.charCodeAt(i)) >>> 0
        }
        var hue = (h % 360) / 360
        var sat = 0.12 + ((h >>> 9) % 14) / 100     // 0.12 .. 0.25
        var lig = 0.22 + ((h >>> 14) % 10) / 100    // 0.22 .. 0.31
        return Qt.hsla(hue, sat, lig, 1)
    }

    StackView.onActivated: {
        appModel.computerLost.connect(computerLost)
        activated = true

        // Returning from a stream segue re-activates this view: pull the live running state
        // now (don't wait for the 3 s resync tick) so the dots and the hero are right at once.
        appModel.resyncRunningState()

        if (appList.currentIndex === -1 && appList.count > 0) {
            appList.currentIndex = 0
        }

        // Give the row active focus on entry so d-pad / arrow keys drive the posters at once
        // instead of a header button capturing focus.
        forceActiveFocus()

        if (!showGames && !showHiddenGames) {
            // Check if there's a direct launch app
            var directLaunchAppIndex = appModel.getDirectLaunchAppIndex();
            if (directLaunchAppIndex >= 0) {
                // Start the direct launch app if nothing else is running
                appList.currentIndex = directLaunchAppIndex
                appList.currentItem.launchOrResumeSelectedApp(false)

                // Set showGames so we will not loop when the stream ends
                showGames = true
            }
        }
    }

    StackView.onDeactivating: {
        appModel.computerLost.disconnect(computerLost)
        activated = false
    }

    // ======================================================================
    //  Hero: the focused app
    // ======================================================================
    readonly property var heroHints: {
        var it = appList.currentItem
        if (!it) return []
        var running = it.appRunning
        var h = [ { btn: "south", label: running ? qsTr("Resume") : qsTr("Play"),
                    action: function() { appView.launchCurrent() } } ]
        if (running) {
            h.push({ btn: "north", label: qsTr("Quit game"), action: function() { appView.quitCurrent() } })
        }
        h.push({ btn: "west", label: qsTr("Options"), action: function() { appView.openCurrentOptions() } })
        return h
    }

    Column {
        id: hero
        visible: appList.currentItem !== null
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: VbTokens.safeX
        anchors.rightMargin: VbTokens.safeX
        anchors.bottom: appList.top
        anchors.bottomMargin: VbTokens.px(72) + VbTokens.px(16)
        spacing: VbTokens.px(20)

        Text {
            id: heroName
            width: parent.width
            text: appList.currentItem ? appList.currentItem.appName : ""
            font.family: VbTokens.fontTitle
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            font.pixelSize: VbTokens.typeHero
            font.letterSpacing: VbTokens.tight(VbTokens.typeHero)
            lineHeight: 0.92
            color: VbTokens.ink
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        Row {
            visible: appList.currentItem !== null && appList.currentItem.appRunning
            spacing: VbTokens.px(12)
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: VbTokens.px(12)
                height: width
                radius: width / 2
                color: VbTokens.live
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Running")
                font.family: VbTokens.fontText
                font.pixelSize: VbTokens.typeMeta
                color: VbTokens.ink2
            }
        }

        // Contextual actions for the focused app. Clickable; the first is the primary one.
        Item {
            width: heroHintRow.implicitWidth
            height: heroHintRow.implicitHeight + VbTokens.px(12)

            Row {
                id: heroHintRow
                anchors.bottom: parent.bottom
                spacing: VbTokens.px(48)

                Repeater {
                    model: appView.heroHints
                    delegate: Item {
                        id: heroHint
                        readonly property bool primary: index === 0
                        implicitWidth: heroHintContent.implicitWidth
                        implicitHeight: heroHintContent.implicitHeight
                        width: implicitWidth
                        height: implicitHeight

                        Row {
                            id: heroHintContent
                            spacing: VbTokens.px(16)
                            VbGlyph {
                                anchors.verticalCenter: parent.verticalCenter
                                btn: modelData.btn
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.label
                                font.family: VbTokens.fontTitle
                                font.weight: Font.DemiBold
                                font.capitalization: Font.AllUppercase
                                font.letterSpacing: VbTokens.typeHint * 0.01
                                font.pixelSize: VbTokens.typeHint
                                color: heroHint.primary ? VbTokens.ink : VbTokens.ink2
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -VbTokens.px(8)
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.action()
                        }
                    }
                }
            }
        }
    }

    // Short settle of the hero when focus moves to another poster.
    Connections {
        target: appList
        function onCurrentIndexChanged() { heroSettle.restart() }
    }
    NumberAnimation {
        id: heroSettle
        target: hero
        property: "opacity"
        from: 0.35
        to: 1
        duration: VbTokens.motionFocus
        easing.type: VbTokens.easeOut
    }

    // ======================================================================
    //  Poster row
    // ======================================================================
    ListView {
        id: appList
        focus: true
        orientation: ListView.Horizontal
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: appHintBar.visible ? appHintBar.top : parent.bottom
        anchors.bottomMargin: (appHintBar.visible ? VbTokens.px(40) : VbTokens.safeBottom) + VbTokens.px(16)
        height: VbTokens.posterH

        // Starts at the title-safe edge and runs off the right one; the focused poster stays
        // between the safe edges and the row scrolls under it.
        leftMargin: VbTokens.safeX
        rightMargin: VbTokens.safeX
        spacing: VbTokens.gapPoster
        cacheBuffer: VbTokens.posterW * 4
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationWraps: false

        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: VbTokens.safeX
        preferredHighlightEnd: width - VbTokens.safeX
        highlightFollowsCurrentItem: true
        highlightMoveDuration: Math.max(1, VbTokens.motionFocus)
        highlightMoveVelocity: -1

        // Focus ring: focusRingWidth, drawn focusRingGap outside the lifted poster.
        highlight: Item {
            width: VbTokens.posterW
            height: appList.height
            Rectangle {
                anchors.centerIn: parent
                readonly property int pad: VbTokens.focusRingGap + VbTokens.focusRingWidth
                width: parent.width * appView.posterLift + 2 * pad
                height: parent.height * appView.posterLift + 2 * pad
                radius: VbTokens.radiusPoster * appView.posterLift + pad
                color: "transparent"
                border.width: VbTokens.focusRingWidth
                border.color: VbTokens.focusBg
                opacity: appView.ringShown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: VbTokens.motionFade } }
            }
        }

        model: appModel

        delegate: ItemDelegate {
            id: appDelegate
            width: VbTokens.posterW
            height: VbTokens.posterH
            padding: 0
            background: null

            readonly property string appName: model.name
            readonly property bool appRunning: model.running
            readonly property bool isCurrent: ListView.isCurrentItem
            readonly property bool lifted: isCurrent && appView.ringShown
            readonly property bool menuOpen: appContextMenu !== null && appContextMenu.opened

            property alias appContextMenu: appContextMenuLoader.item

            z: lifted ? 2 : 1
            scale: lifted ? appView.posterLift : 1
            Behavior on scale { NumberAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }

            // Dim the app if it's hidden
            opacity: model.hidden ? 0.4 : 1.0

            // ---- Poster ----
            // Flat tone, always underneath: shows while the art loads and when there is none.
            Rectangle {
                id: posterTone
                anchors.fill: parent
                radius: VbTokens.radiusPoster
                color: appView.toneFor(model.name)
            }

            // Box art, cropped to the poster and clipped to its rounded corners.
            Item {
                id: artFrame
                anchors.fill: parent
                readonly property bool artShown: appIcon.status === Image.Ready && !appIcon.isPlaceholder
                visible: artShown
                layer.enabled: artShown
                layer.smooth: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: posterMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }

                Image {
                    property bool isPlaceholder: false

                    id: appIcon
                    anchors.fill: parent
                    source: model.boxart
                    fillMode: Image.PreserveAspectCrop
                    clip: true
                    mipmap: true

                    onSourceSizeChanged: {
                        // Nearly all of Nvidia's official box art does not match the dimensions of placeholder
                        // images, however the one known exception is Overcooked. Therefore, we only execute
                        // the image size checks if this is not an app collector game. We know the officially
                        // supported games all have box art, so this check is not required.
                        if (!model.isAppCollectorGame &&
                            ((sourceSize.width === 130 && sourceSize.height === 180) || // GFE 2.0 placeholder image
                             (sourceSize.width === 628 && sourceSize.height === 888) || // GFE 3.0 placeholder image
                             (sourceSize.width === 200 && sourceSize.height === 266)))  // Our no_app_image.png
                        {
                            isPlaceholder = true
                        }
                        else
                        {
                            isPlaceholder = false
                        }
                    }
                }
            }

            Item {
                id: posterMask
                anchors.fill: parent
                layer.enabled: true
                visible: false
                Rectangle {
                    anchors.fill: parent
                    radius: VbTokens.radiusPoster
                    color: "black"
                }
            }

            // Name on the flat tone only (the hero names the focused app; art carries its own).
            Text {
                visible: !artFrame.artShown
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: VbTokens.px(24)
                text: model.name
                font.family: VbTokens.fontTitle
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                font.pixelSize: VbTokens.typePoster
                font.letterSpacing: VbTokens.tight(VbTokens.typePoster)
                lineHeight: 0.92
                // Posters are dark in both themes: fixed light ink, like the art they stand in for.
                color: "#F3F1EC"
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
            }

            // Running: small live dot, top right. Posters stay dark in both themes, so this is
            // the dark-theme live green with a soft halo to read on any art.
            Rectangle {
                visible: model.running
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: VbTokens.px(24) - VbTokens.px(4)
                width: VbTokens.px(14) + 2 * VbTokens.px(4)
                height: width
                radius: width / 2
                color: Qt.rgba(0, 0, 0, 0.25)
                Rectangle {
                    anchors.centerIn: parent
                    width: VbTokens.px(14)
                    height: width
                    radius: width / 2
                    color: "#6FD49B"
                }
            }

            // Activation blip (A / Enter / click), same funnel as NavigableItemDelegate.
            Connections {
                target: appDelegate
                function onClicked() {
                    UiSoundManager.activated()
                }
            }

            function launchOrResumeSelectedApp(quitExistingApp)
            {
                // Idempotent: a duplicate clicked() from the same A press
                // (or a double-tap) must not push a second StreamSegue.
                if (stackView.busy) {
                    return
                }
                var runningId = appModel.getRunningAppId()
                if (runningId !== 0 && runningId !== model.appid) {
                    if (quitExistingApp) {
                        quitAppDialog.appName = appModel.getRunningAppName()
                        quitAppDialog.segueToStream = true
                        quitAppDialog.nextAppName = model.name
                        quitAppDialog.nextAppIndex = index
                        quitAppDialog.open()
                    }

                    return
                }

                var component = Qt.createComponent("StreamSegue.qml")
                var segue = component.createObject(stackView, {
                                                       "appName": model.name,
                                                       "session": appModel.createSessionForApp(index),
                                                       "isResume": runningId === model.appid
                                                   })
                stackView.push(segue)
            }

            function doQuitGame() {
                quitAppDialog.appName = appModel.getRunningAppName()
                quitAppDialog.segueToStream = false
                quitAppDialog.open()
            }

            function openOptions() {
                // Keyboard/gamepad driven, so open() rather than popup()
                if (appContextMenu) {
                    appContextMenu.open()
                }
            }

            onPressed: appList.currentIndex = index

            onClicked: {
                // Activating an app ALWAYS launches; for the app whose session is already
                // running this resumes the stream directly. launchOrResumeSelectedApp() shows
                // the quit-first confirmation when a DIFFERENT app is running.
                launchOrResumeSelectedApp(true)
            }

            onPressAndHold: {
                appList.currentIndex = index
                // popup() ensures the menu appears under the mouse cursor
                if (!appContextMenu) {
                    return
                }
                if (appContextMenu.popup) {
                    appContextMenu.popup()
                }
                else {
                    // Qt 5.9 doesn't have popup()
                    appContextMenu.open()
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton;
                onClicked: {
                    parent.pressAndHold()
                }
            }

            // ---- Keys: one row. Left / right move, up goes to the header. ----
            Keys.onLeftPressed: (event) => {
                appList.decrementCurrentIndex()
                event.accepted = true
            }
            Keys.onRightPressed: (event) => {
                appList.incrementCurrentIndex()
                event.accepted = true
            }
            Keys.onUpPressed: (event) => {
                appView.focusHeader(appDelegate)
                event.accepted = true
            }
            // LOAD-BEARING: ItemDelegate only activates on Space natively; A / Enter need these
            // (removing them bricked A on-device). Push sites guard against a duplicate clicked().
            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()
            // Ⓧ (Key_Menu): the app's options.
            Keys.onMenuPressed: openOptions()

            Loader {
                id: appContextMenuLoader
                asynchronous: true
                sourceComponent: NavigableMenu {
                    id: appContextMenu
                    initiator: appContextMenuLoader.parent

                    // Per-game profiles: bump to re-evaluate hasProfile() bindings after
                    // a save/clear (QML can't observe QSettings directly).
                    property int profileRev: 0
                    readonly property bool hasGameProfile: {
                        profileRev; // re-evaluation dependency
                        return AppProfileManager.hasProfile(appModel.getComputerUuid(), model.appid)
                    }

                    NavigableMenuItem {
                        text: model.running ? qsTr("Resume Game") : qsTr("Launch Game")
                        onTriggered: launchOrResumeSelectedApp(true)
                    }
                    NavigableMenuItem {
                        text: qsTr("Quit Game")
                        onTriggered: doQuitGame()
                        visible: model.running
                    }
                    NavigableMenuItem {
                        checkable: true
                        checked: model.directLaunch
                        text: qsTr("Direct Launch")
                        onTriggered: appModel.setAppDirectLaunch(model.index, !model.directLaunch)
                        enabled: !model.hidden

                        ToolTip.text: qsTr("Launch this app immediately when the host is selected, bypassing the app selection grid.")
                        ToolTip.delay: 1000
                        ToolTip.timeout: 3000
                        ToolTip.visible: hovered
                    }
                    NavigableMenuItem {
                        // Snapshot the CURRENT global settings (resolution/FPS/bitrate/HDR)
                        // as this game's stream profile, applied automatically at launch.
                        text: appContextMenu.hasGameProfile ? qsTr("Update Game Profile from Current Settings")
                                                            : qsTr("Save Current Settings as Game Profile")
                        onTriggered: {
                            AppProfileManager.saveCurrentAsProfile(appModel.getComputerUuid(), model.appid)
                            appContextMenu.profileRev++
                        }

                        ToolTip.text: qsTr("Store the current resolution, FPS, bitrate and HDR settings as this game's profile. Streams of this game will use the profile instead of the global settings.")
                        ToolTip.delay: 1000
                        ToolTip.timeout: 5000
                        ToolTip.visible: hovered
                    }
                    NavigableMenuItem {
                        text: {
                            appContextMenu.profileRev; // re-evaluation dependency
                            return qsTr("Clear Game Profile (%1)").arg(AppProfileManager.profileSummary(appModel.getComputerUuid(), model.appid))
                        }
                        visible: appContextMenu.hasGameProfile
                        onTriggered: {
                            AppProfileManager.clearProfile(appModel.getComputerUuid(), model.appid)
                            appContextMenu.profileRev++
                        }

                        ToolTip.text: qsTr("Remove this game's stream profile and go back to the global settings.")
                        ToolTip.delay: 1000
                        ToolTip.timeout: 5000
                        ToolTip.visible: hovered
                    }
                    NavigableMenuItem {
                        checkable: true
                        checked: model.hidden
                        text: qsTr("Hide Game")
                        onTriggered: appModel.setAppHidden(model.index, !model.hidden)
                        enabled: model.hidden || (!model.running && !model.directLaunch)

                        ToolTip.text: qsTr("Hide this game from the app grid. To access hidden games, right-click on the host and choose %1.").arg(qsTr("View All Apps"))
                        ToolTip.delay: 1000
                        ToolTip.timeout: 5000
                        ToolTip.visible: hovered
                    }
                }
            }
        }
    }

    // Empty state: one short line where the row would be.
    Text {
        visible: appList.count === 0
        anchors.left: parent.left
        anchors.leftMargin: VbTokens.safeX
        anchors.right: parent.right
        anchors.rightMargin: VbTokens.safeX
        anchors.verticalCenter: appList.verticalCenter
        text: qsTr("No apps to show. Some may be hidden.")
        font.family: VbTokens.fontText
        font.pixelSize: VbTokens.typeRow
        color: VbTokens.ink2
        elide: Text.ElideRight
    }

    // ======================================================================
    //  Screen hints
    // ======================================================================
    VbHintBar {
        id: appHintBar
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        // The glyphs' bottom edge sits on the safe bottom margin.
        anchors.bottomMargin: Math.max(0, VbTokens.safeBottom - (height - VbTokens.glyphSize) / 2)
        hints: [ { btn: "east", label: qsTr("Hosts"), action: function() { window.goBack() } } ]
        hintsRight: [ { btn: "menu", label: qsTr("Settings"),
                        action: function() { window.navigateTo("qrc:/gui/SettingsView.qml", "SettingsView") } } ]
    }

    NavigableMessageDialog {
        id: quitAppDialog
        property string appName : ""
        property bool segueToStream : false
        property string nextAppName: ""
        property int nextAppIndex: 0
        text:qsTr("Are you sure you want to quit %1? Any unsaved progress will be lost.").arg(appName)
        standardButtons: Dialog.Yes | Dialog.No

        function quitApp() {
            var component = Qt.createComponent("QuitSegue.qml")
            var params = {"appName": appName, "quitRunningAppFn": function() { appModel.quitRunningApp() }}
            if (segueToStream) {
                // Store the session and app name if we're going to stream after
                // successfully quitting the old app.
                params.nextAppName = nextAppName
                params.nextSession = appModel.createSessionForApp(nextAppIndex)
            }
            else {
                params.nextAppName = null
                params.nextSession = null
            }

            stackView.push(component.createObject(stackView, params))
        }

        onAccepted: quitApp()
    }
}
