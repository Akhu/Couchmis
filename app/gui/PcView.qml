import QtQuick 2.15
import QtQuick.Controls 2.2
import Theme 1.0
import QtQuick.Layouts 1.3
import QtQuick.Shapes 1.15

import ComputerModel 1.0
import Vibemis.Redesign 1.0

import ComputerManager 1.0
import StreamingPreferences 1.0
import SystemProperties 1.0
import SdlGamepadKeyNavigation 1.0

// Hosts screen. "HOSTS", then one row of host tiles plus an "Add host" tile, vertically centred
// between the global header (main.qml) and the hint bar. More hosts than fit: the row scrolls
// sideways and follows the focused tile.
//
// The row is a GridView flowing top-to-bottom with a single row (NavigableItemDelegate needs a
// GridView), so every column holds one tile and the view scrolls horizontally.
FocusScope {
    id: pcView

    property ComputerModel computerModel : createModel()

    objectName: qsTr("Hosts")

    // Called by the global toolbar's Refresh button (main.qml) — re-poll for hosts.
    function refreshView() {
        ComputerManager.startPolling()
    }

    Component.onCompleted: {
        // Don't show any highlighted item until interacting with them.
        // We do this here instead of onActivated to avoid losing the user's
        // selection when backing out of a different page of the app.
        pcGrid.currentIndex = -1
    }

    // Note: Any initialization done here that is critical for streaming must
    // also be done in CliStartStreamSegue.qml, since this code does not run
    // for command-line initiated streams.
    StackView.onActivated: {
        // Setup signals on CM
        ComputerManager.computerAddCompleted.connect(addComplete)

        // Highlight the first item if a gamepad is connected
        if (pcGrid.currentIndex == -1 && SdlGamepadKeyNavigation.getConnectedGamepads() > 0) {
            pcGrid.currentIndex = 0
        }

        // Give the row active focus on entry so d-pad / arrow keys drive the host tiles
        // immediately. Without this, active focus can land on a header toolbar button (the
        // Settings gear), and arrow/d-pad keys never reach the tiles — observed as "focus stuck
        // on the gear, DOWN doesn't move to the grid" (headless gamescope, where StackView's
        // implicit focus hand-off to the current item doesn't win over the header buttons).
        pcGrid.forceActiveFocus()
    }

    StackView.onDeactivating: {
        ComputerManager.computerAddCompleted.disconnect(addComplete)
    }

    function pairingComplete(error)
    {
        console.log("PcView.pairingComplete called with error:", error)

        // Close all pairing dialogs
        pairDialog.close()
        otpPairDialog.close()
        otpProgressDialog.close()

        // Display a failed dialog if we got an error
        if (error !== undefined) {
            console.log("PcView: Showing error dialog:", error)
            errorDialog.text = error
            errorDialog.helpText = ""
            errorDialog.open()
        } else {
            console.log("PcView: Pairing successful, attempting navigation")

            // Successful pairing - navigate to AppView like Android does
            // Find the computer that was just paired (should now be paired)
            // Use OTP dialog's computer index if available, otherwise find first paired computer
            var targetIndex = otpPairDialog.computerIndex >= 0 ? otpPairDialog.computerIndex : -1

            console.log("PcView: Target index for navigation:", targetIndex)

            if (targetIndex >= 0) {
                console.log("PcView: Creating AppView for computer index:", targetIndex)

                // Navigate to the AppView for the newly paired computer
                var component = Qt.createComponent("AppView.qml")
                var midx = computerModel.index(targetIndex, 0)
                var appView = component.createObject(stackView, {
                    "computerIndex": targetIndex,
                    "objectName": computerModel.data(midx, ComputerModel.NameRole) || "Computer",
                    // Pass the host status so the global toolbar's 1b header shows the right dot/badge/transport
                    // (code-review: fresh-pair path was missing these). ComputerModel roles.
                    "hostOnline": computerModel.data(midx, ComputerModel.OnlineRole) || false,
                    "hostType": computerModel.data(midx, ComputerModel.HostTypeRole) || "",
                    "hostTransport": computerModel.data(midx, ComputerModel.TransportRole) || ""
                })
                stackView.push(appView)

                console.log("PcView: Navigation completed")
            } else {
                console.log("PcView: No valid target index, cannot navigate")
            }
        }
    }

    function addComplete(success, detectedPortBlocking)
    {
        if (!success) {
            errorDialog.text = qsTr("Unable to connect to the specified PC.")

            if (detectedPortBlocking) {
                errorDialog.text += "\n\n" + qsTr("This PC's Internet connection is blocking Moonlight. Streaming over the Internet may not work while connected to this network.")
            }
            else {
                errorDialog.helpText = qsTr("Click the Help button for possible solutions.")
            }

            errorDialog.open()
        }
    }

    function createModel()
    {
        var model = Qt.createQmlObject('import ComputerModel 1.0; ComputerModel {}', parent, '')
        model.initialize(ComputerManager)
        model.pairingCompleted.connect(pairingComplete)
        model.connectionTestCompleted.connect(testConnectionDialog.connectionTestComplete)
        return model
    }

    // ---- Hints, bottom right. Max three: the primary verb follows the focused tile. ----
    VbHintBar {
        id: pcHintBar
        z: 10
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        // The hint row is centred in footerH; this puts the glyphs' bottom edge on safeBottom.
        anchors.bottomMargin: Math.max(0, VbTokens.safeBottom - (VbTokens.footerH - VbTokens.glyphSize) / 2)

        readonly property Item cur: pcGrid.currentItem
        readonly property bool onHost: !pcGrid.ghostShown && cur !== null
        hints: {
            var h = []
            var primary = qsTr("Open")
            if (pcGrid.ghostShown) primary = qsTr("Add host")
            else if (onHost && !cur.hostOnline) primary = qsTr("Options")
            else if (onHost && !cur.hostPaired) primary = qsTr("Pair")
            h.push({ btn: "south", label: primary, action: function() { pcGrid.activateCurrent() } })
            // X (Key_Menu) opens the host options sheet. Offline hosts already open it with A.
            if (onHost && cur.hostOnline) {
                h.push({ btn: "west", label: qsTr("Options"), action: function() { pcGrid.openOptions() } })
            }
            h.push({ btn: "menu", label: qsTr("Settings"),
                     action: function() { window.navigateTo("qrc:/gui/SettingsView.qml", "SettingsView") } })
            return h
        }
    }

    // ---- Title + row, centred in the space above the hints ----
    Item {
        id: body
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: pcHintBar.visible ? pcHintBar.top : parent.bottom
        anchors.bottomMargin: pcHintBar.visible ? 0 : VbTokens.safeBottom

        Column {
            id: block
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: VbTokens.px(36)

            Text {
                x: VbTokens.safeX
                width: parent.width - 2 * VbTokens.safeX
                text: qsTr("Hosts")
                color: VbTokens.ink
                font.family: VbTokens.fontTitle
                font.weight: Font.Bold
                font.capitalization: Font.AllUppercase
                font.pixelSize: VbTokens.typeScreen
                font.letterSpacing: VbTokens.tight(VbTokens.typeScreen)
                lineHeight: 0.92
                elide: Text.ElideRight
            }

            // Searching / empty state: one short line.
            Row {
                x: VbTokens.safeX
                visible: pcGrid.count === 0
                spacing: VbTokens.px(12)

                Rectangle {
                    id: searchDot
                    visible: StreamingPreferences.enableMdns
                    anchors.verticalCenter: parent.verticalCenter
                    width: VbTokens.px(12)
                    height: width
                    radius: width / 2
                    color: VbTokens.ink3
                    SequentialAnimation on opacity {
                        running: searchDot.visible && pcGrid.count === 0 && !VbTokens.reduceMotion
                        loops: Animation.Infinite
                        NumberAnimation { from: 1; to: 0.35; duration: VbTokens.onlinePulseMs / 2; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.35; to: 1; duration: VbTokens.onlinePulseMs / 2; easing.type: Easing.InOutSine }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: StreamingPreferences.enableMdns ? qsTr("Looking for hosts on your network")
                                                          : qsTr("Add your host by its address")
                    color: VbTokens.ink2
                    font.family: VbTokens.fontText
                    font.pixelSize: VbTokens.typeMeta
                }
            }

            // Room above and below the row for the focus ring and lift (the view does not clip).
            Item {
                width: parent.width
                height: VbTokens.tileH + 2 * VbTokens.px(12)

                GridView {
                    id: pcGrid
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: VbTokens.tileH
                    focus: true
                    activeFocusOnTab: true

                    model: computerModel
                    flow: GridView.FlowTopToBottom
                    cellWidth: VbTokens.tileW + VbTokens.gapTile
                    cellHeight: VbTokens.tileH
                    leftMargin: VbTokens.safeX
                    rightMargin: VbTokens.safeX
                    boundsBehavior: Flickable.StopAtBounds
                    cacheBuffer: VbTokens.tileW * 2

                    // Keep the focused tile inside the safe area with an animated move: the view
                    // follows an invisible highlight that glides between cells.
                    highlight: Item { width: pcGrid.cellWidth; height: pcGrid.cellHeight }
                    highlightFollowsCurrentItem: true
                    highlightMoveDuration: VbTokens.motionPush
                    highlightRangeMode: GridView.ApplyRange
                    preferredHighlightBegin: VbTokens.safeX
                    preferredHighlightEnd: width - VbTokens.safeX + VbTokens.gapTile

                    // Freeze repro hardening: when focus enters the row from the global toolbar
                    // (press Down from a header button), land on a REAL host delegate so the d-pad
                    // drives the tiles immediately. With currentIndex still -1 the view had no
                    // current item to move from.
                    //
                    // The ghost-selection reset lives here too (QML forbids a second
                    // onActiveFocusChanged — a duplicate handler fails the WHOLE component at
                    // runtime, which shipped one beta as a blank home page): losing focus also
                    // clears the ghost d-pad selection.
                    onActiveFocusChanged: {
                        if (activeFocus && currentIndex === -1 && count > 0) {
                            currentIndex = 0
                        }
                        if (!activeFocus) {
                            ghostSelected = false
                        }
                    }

                    // D-pad selection state for the "Add host" tile — WITHOUT focus. The freeze RCA
                    // forbids focusing a non-delegate inside the view's focus scope, so the view
                    // keeps activeFocus + currentIndex and the tile merely PAINTS selected; A/Return
                    // on the current delegate opens Add host while this is set. Cleared by any
                    // Left, index move, or focus loss.
                    property bool ghostSelected: false
                    // With no hosts at all there is no delegate to hold focus: the Add host tile
                    // reads as focused while the row has focus, and A opens it (handled below).
                    readonly property bool ghostShown: ghostSelected || (count === 0 && activeFocus)
                    onCurrentIndexChanged: ghostSelected = false

                    function selectGhost() {
                        ghostSelected = true
                        revealFooter()
                    }

                    // Scroll the Add host tile fully into the safe area (only ever forward).
                    function revealFooter() {
                        if (!footerItem) return
                        var maxX = originX + contentWidth + rightMargin - width
                        var target = Math.min(maxX, footerItem.x + footerItem.width + VbTokens.safeX - width)
                        if (target > contentX) {
                            revealAnim.to = target
                            revealAnim.restart()
                        }
                    }
                    NumberAnimation {
                        id: revealAnim
                        target: pcGrid
                        property: "contentX"
                        duration: VbTokens.motionPush
                        easing.type: VbTokens.easeOutStrong
                    }

                    // A / Return on the focused tile (also the hint bar's primary action).
                    function activateCurrent() {
                        if (ghostShown) {
                            addPcDialog.open()
                        }
                        else if (currentItem) {
                            currentItem.clicked()
                        }
                    }
                    function openOptions() {
                        if (!ghostShown && currentItem && currentItem.pcContextMenu) {
                            currentItem.pcContextMenu.open()
                        }
                    }

                    // Y (mapped to Key_Yellow in sdlgamepadkeynavigation.cpp; Y on a keyboard)
                    // opens Add host from anywhere on the row. With no hosts, A / Return opens it too.
                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Yellow) {
                            addPcDialog.open()
                            event.accepted = true
                        }
                        else if (count === 0 && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
                            addPcDialog.open()
                            event.accepted = true
                        }
                        // CRITICAL freeze RCA: there is deliberately no branch that gives the Add host
                        // tile focus. Giving a non-delegate item focus inside the view's focus scope
                        // started a focus war with the view's own focus management (170% CPU spin,
                        // every input hijacked, gamepad dead / touch-only).
                    }

                    // Ctrl+N / the platform "New" shortcut, previously on the header's Add PC button.
                    Shortcut {
                        sequence: StandardKey.New
                        enabled: pcView.StackView.status === StackView.Active
                        onActivated: addPcDialog.open()
                    }

                    delegate: NavigableItemDelegate {
                        id: pcDelegate
                        width: VbTokens.tileW
                        height: VbTokens.tileH
                        grid: pcGrid
                        z: highlighted ? 2 : 1

                        // The Material style paints an always-visible SQUARE-cornered surface
                        // behind every ItemDelegate. The tile supplies all visuals.
                        background: null

                        property alias pcContextMenu : pcContextMenuLoader.item
                        // Read by the hint bar to name the primary action truthfully.
                        readonly property bool hostOnline: model.online
                        readonly property bool hostPaired: model.paired

                        // Single row: Left / Right walk the tiles, Right past the last one selects
                        // the Add host tile as a pure SELECTION (pcGrid.ghostSelected) — focus and
                        // currentIndex never leave this delegate, so the focus-war freeze class is
                        // impossible by construction. Down does nothing; Up goes to the header.
                        Keys.onRightPressed: {
                            if (pcGrid.ghostSelected) {
                                return
                            }
                            if (index === pcGrid.count - 1) {
                                pcGrid.selectGhost()
                            }
                            else {
                                pcGrid.currentIndex = index + 1
                            }
                        }
                        Keys.onLeftPressed: {
                            if (pcGrid.ghostSelected) {
                                pcGrid.ghostSelected = false
                            }
                            else if (index > 0) {
                                pcGrid.currentIndex = index - 1
                            }
                        }
                        Keys.onDownPressed: {
                            // Nothing below the row (the hints are not focusable).
                        }
                        Keys.onUpPressed: {
                            if (pcGrid.ghostSelected) {
                                pcGrid.ghostSelected = false
                            }
                            // Launch blocker, on-device-validated RCA: hop focus to the toolbar.
                            // The upstream one-liner `nextItemInFocusChain(false).forceActiveFocus()`
                            // is structurally broken in this nesting — the delegate's chain-previous
                            // is the view itself (its ancestor FocusScope), and focusing an ancestor
                            // just re-descends into this same delegate (observed: focus never left
                            // the tile). Walk the chain PAST ancestors to the first real outside item
                            // (the toolbar buttons).
                            var prev = pcDelegate.nextItemInFocusChain(false)
                            var guard = 0
                            while (prev && guard++ < 8) {
                                var isAncestor = false
                                for (var p = pcDelegate.parent; p; p = p.parent) {
                                    if (p === prev) { isAncestor = true; break }
                                }
                                if (!isAncestor) {
                                    break
                                }
                                prev = prev.nextItemInFocusChain(false)
                            }
                            if (prev) {
                                prev.forceActiveFocus(Qt.TabFocus)
                            }
                        }
                        // The manual clicked() calls are REQUIRED (ItemDelegate has no
                        // native Return/Enter activation — removing these bricked A on-device in
                        // 0.2.0-alpha.001). The double-push symptom is fixed by the stackView.busy
                        // guard in onClicked below, which turns any duplicate activation into a no-op.
                        Keys.onReturnPressed: {
                            if (pcGrid.ghostSelected) {
                                addPcDialog.open()
                            }
                            else {
                                clicked()
                            }
                        }
                        Keys.onEnterPressed: {
                            if (pcGrid.ghostSelected) {
                                addPcDialog.open()
                            }
                            else {
                                clicked()
                            }
                        }

                        VbHostCard {
                            id: hostCard
                            anchors.fill: parent
                            hostName: model.name
                            online: model.online
                            paired: model.paired
                            statusUnknown: model.statusUnknown
                            busy: model.busy
                            // Exactly ONE selection at a time — the tile yields its focus look
                            // while the Add host tile is d-pad-selected (focus stays here invisibly).
                            focused: highlighted && !pcGrid.ghostSelected
                            // Not drawn on the tile; kept for the card API.
                            accessText: model.paired
                                        ? (model.permissionSummary && model.permissionSummary !== ""
                                           ? qsTr("Paired · ") + model.permissionSummary
                                           : qsTr("Paired"))
                                        : (model.online ? qsTr("Tap to pair") : "")
                            hostBadge: model.hostType
                            badgeAccent: model.hostType !== "SUNSHINE"
                            metaText: model.online
                                      ? (model.latencyText !== "" ? model.latencyText + " · " + model.transport : model.transport)
                                      : (model.lastSeenText !== "" ? qsTr("Last seen ") + model.lastSeenText : "")
                        }

                        Loader {
                            id: pcContextMenuLoader
                            asynchronous: true
                            // The host options sheet (VbHostSheet), presented gamepad-first.
                            sourceComponent: VbHostSheet {
                                id: pcContextMenu
                                initiator: pcContextMenuLoader.parent
                                hostName: model.name
                                online: model.online
                                apolloHost: model.hostType !== "SUNSHINE"
                                hostBadge: model.hostType
                                subtitleLine: model.permissionSummary + (model.transport ? " · " + model.transport : "")
                                actions: [
                                    {
                                        label: qsTr("View all apps"), icon: "apps",
                                        visible: model.online && model.paired,
                                        trigger: function() {
                                            var component = Qt.createComponent("AppView.qml")
                                            var appView = component.createObject(stackView, {"computerIndex": index, "objectName": model.name, "showHiddenGames": true, "hostOnline": model.online, "hostType": model.hostType, "hostTransport": model.transport})
                                            stackView.push(appView)
                                        }
                                    },
                                    {
                                        label: qsTr("Wake PC"), icon: "wake",
                                        visible: !model.online && model.wakeable,
                                        trigger: function() { computerModel.wakeComputer(index) }
                                    },
                                    {
                                        label: qsTr("Pair"), icon: "pair",
                                        visible: model.online && !model.paired,
                                        trigger: function() {
                                            // Use standard pairing for GeForce Experience
                                            var pin = computerModel.generatePinString()
                                            computerModel.pairComputer(index, pin)
                                            pairDialog.pin = pin
                                            pairDialog.open()
                                        }
                                    },
                                    {
                                        label: qsTr("Pair using OTP"), icon: "pair",
                                        visible: model.online && !model.paired && model.isApolloServer,
                                        trigger: function() {
                                            // Pairing starts in otpPairDialog.onOpened
                                            otpPairDialog.computerIndex = index
                                            otpPairDialog.open()
                                        }
                                    },
                                    {
                                        label: qsTr("Test network"), icon: "network",
                                        visible: true,
                                        trigger: function() {
                                            computerModel.testConnectionForComputer(index)
                                            testConnectionDialog.open()
                                        }
                                    },
                                    {
                                        label: qsTr("Rename"), icon: "rename",
                                        visible: true,
                                        trigger: function() {
                                            renamePcDialog.pcIndex = index
                                            renamePcDialog.originalName = model.name
                                            renamePcDialog.open()
                                        }
                                    },
                                    {
                                        label: qsTr("View details & permissions"), icon: "details",
                                        visible: true,
                                        trigger: function() {
                                            showPcDetailsDialog.pcDetails = model.details
                                            showPcDetailsDialog.open()
                                        }
                                    },
                                    {
                                        label: qsTr("Delete PC"), icon: "delete", danger: true,
                                        visible: true,
                                        trigger: function() {
                                            deletePcDialog.pcIndex = index
                                            deletePcDialog.pcName = model.name
                                            deletePcDialog.open()
                                        }
                                    }
                                ]
                            }
                        }

                        onClicked: {
                            // Idempotent activation — if the stack is already mid-push
                            // (a duplicate clicked() from the same A press, or a double-tap), drop it.
                            // THIS is the actual double-Back fix: one activation, one AppView, one Back.
                            if (stackView.busy) {
                                return
                            }
                            // While the Add host tile is selected, the Keys handler above owns
                            // activation (it opened the dialog on key press) — swallow any click that
                            // still reaches the delegate so it can't ALSO activate the tile underneath.
                            // A stray tap while ghost-selected just clears the selection (self-healing).
                            if (pcGrid.ghostSelected) {
                                pcGrid.ghostSelected = false
                                return
                            }
                            if (model.online) {
                                if (!model.serverSupported) {
                                    errorDialog.text = qsTr("The version of GeForce Experience on %1 is not supported by this build of Moonlight. You must update Moonlight to stream from %1.").arg(model.name)
                                    errorDialog.helpText = ""
                                    errorDialog.open()
                                }
                                else if (model.paired) {
                                    // go to game view
                                    var component = Qt.createComponent("AppView.qml")
                                    var appView = component.createObject(stackView, {"computerIndex": index, "objectName": model.name, "hostOnline": model.online, "hostType": model.hostType, "hostTransport": model.transport})
                                    stackView.push(appView)
                                }
                                else {
                                    // OTP pairing for any non-GFE server (Vibepollo / Apollo / Sunshine).
                                    // The dialog generates the PIN, starts the handshake immediately
                                    // (via onOpened), then shows the PIN and instructions.
                                    if (model.isApolloServer) {
                                        otpPairDialog.computerIndex = index
                                        otpPairDialog.open()
                                        // pairing is started inside otpPairDialog.onOpened
                                    } else {
                                        // Default to standard PIN pairing on click
                                        var pin = computerModel.generatePinString()

                                        // Kick off pairing in the background
                                        computerModel.pairComputer(index, pin)

                                        // Display the pairing dialog
                                        pairDialog.pin = pin
                                        pairDialog.open()
                                    }
                                }
                            } else if (!model.online) {
                                // Using open() here because it may be activated by keyboard
                                pcContextMenu.open()
                            }
                        }

                        onPressAndHold: {
                            // The host options sheet slides in from the right edge
                            // (not positioned under the cursor like the old context menu).
                            pcContextMenu.open()
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.RightButton;
                            onClicked: {
                                parent.pressAndHold()
                            }
                        }

                        Keys.onMenuPressed: {
                            // We must use open() here so the menu is positioned on
                            // the ItemDelegate and not where the mouse cursor is
                            pcContextMenu.open()
                        }

                        Keys.onDeletePressed: {
                            deletePcDialog.pcIndex = index
                            deletePcDialog.pcName = model.name
                            deletePcDialog.open()
                        }
                    }

                    // "Add host" tile, right after the last host. A GridView footer fits here: with
                    // a single row every column is full, so the footer sits inline as the next tile
                    // and counts in contentWidth (always reachable by scrolling). Never focusable —
                    // see ghostSelected above.
                    footer: Item {
                        id: addTile
                        readonly property bool selected: pcGrid.ghostShown
                        width: VbTokens.px(240)
                        height: VbTokens.tileH

                        Item {
                            id: addFace
                            anchors.fill: parent
                            scale: addTile.selected ? VbTokens.focusLift : 1.0
                            Behavior on scale { NumberAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }

                            readonly property color fg: addTile.selected ? VbTokens.focusInk
                                                       : (addMouse.containsMouse ? VbTokens.ink : VbTokens.ink2)

                            // Focus ring, outside a gap.
                            Rectangle {
                                readonly property int out: VbTokens.focusRingGap + VbTokens.focusRingWidth
                                anchors.fill: parent
                                anchors.margins: -out
                                radius: VbTokens.radiusTile + out
                                color: "transparent"
                                border.width: VbTokens.focusRingWidth
                                border.color: VbTokens.focusBg
                                antialiasing: true
                                opacity: addTile.selected ? 1 : 0
                                visible: opacity > 0
                                Behavior on opacity { NumberAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: VbTokens.radiusTile
                                antialiasing: true
                                color: addTile.selected ? VbTokens.focusBg
                                     : (addMouse.containsMouse ? VbTokens.surface : "transparent")
                                border.width: addTile.selected ? 0 : Math.max(1, VbTokens.px(2))
                                border.color: VbTokens.line
                                Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: VbTokens.px(18)

                                Item {
                                    id: plusIcon
                                    readonly property int size: VbTokens.px(56)
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: size
                                    height: size
                                    Shape {
                                        width: 48
                                        height: 48
                                        scale: plusIcon.size / 48
                                        transformOrigin: Item.TopLeft
                                        preferredRendererType: Shape.CurveRenderer
                                        ShapePath {
                                            strokeColor: addFace.fg
                                            strokeWidth: 2.6
                                            fillColor: "transparent"
                                            capStyle: ShapePath.RoundCap
                                            PathSvg { path: "M24 12v24 M12 24h24" }
                                        }
                                    }
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: qsTr("Add host")
                                    color: addFace.fg
                                    font.family: VbTokens.fontText
                                    font.pixelSize: VbTokens.typeMeta
                                }
                            }
                        }

                        MouseArea {
                            id: addMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: addPcDialog.open()
                        }
                    }
                }
            }
        }
    }

    ErrorMessageDialog {
        id: errorDialog

        // Using Setup-Guide here instead of Troubleshooting because it's likely that users
        // will arrive here by forgetting to enable GameStream or not forwarding ports.
        helpUrl: "https://github.com/moonlight-stream/moonlight-docs/wiki/Setup-Guide"
    }

    NavigableMessageDialog {
        id: pairDialog

        // Pairing dialog must be modal to prevent double-clicks from triggering
        // pairing twice
        modal: true
        closePolicy: Popup.CloseOnEscape

        // don't allow edits to the rest of the window while open
        property string pin : "0000"
        text:qsTr("Please enter %1 on your host PC. This dialog will close when pairing is completed.").arg(pin)+"\n\n"+
             qsTr("If your host PC is running Sunshine, navigate to the Sunshine web UI to enter the PIN.")
        standardButtons: Dialog.Cancel
        onRejected: {
            // FIXME: We should interrupt pairing here
        }
    }

    NavigableMessageDialog {
        id: deletePcDialog
        // don't allow edits to the rest of the window while open
        property int pcIndex : -1
        property string pcName : ""
        text: qsTr("Are you sure you want to remove '%1'?").arg(pcName)
        standardButtons: Dialog.Yes | Dialog.No

        onAccepted: {
            computerModel.deleteComputer(pcIndex)
        }
    }

    NavigableMessageDialog {
        id: testConnectionDialog
        closePolicy: Popup.CloseOnEscape
        standardButtons: Dialog.Ok

        onAboutToShow: {
            testConnectionDialog.text = qsTr("Moonlight is testing your network connection to determine if any required ports are blocked.") + "\n\n" + qsTr("This may take a few seconds…")
            showSpinner = true
        }

        function connectionTestComplete(result, blockedPorts)
        {
            if (result === -1) {
                text = qsTr("The network test could not be performed because none of Moonlight's connection testing servers were reachable from this PC. Check your Internet connection or try again later.")
                imageSrc = "qrc:/res/baseline-warning-24px.svg"
            }
            else if (result === 0) {
                text = qsTr("This network does not appear to be blocking Moonlight. If you still have trouble connecting, check your PC's firewall settings.") + "\n\n" + qsTr("If you are trying to stream over the Internet, install the Moonlight Internet Hosting Tool on your gaming PC and run the included Internet Streaming Tester to check your gaming PC's Internet connection.")
                imageSrc = "qrc:/res/baseline-check_circle_outline-24px.svg"
            }
            else {
                text = qsTr("Your PC's current network connection seems to be blocking Moonlight. Streaming over the Internet may not work while connected to this network.") + "\n\n" + qsTr("The following network ports were blocked:") + "\n"
                text += blockedPorts
                imageSrc = "qrc:/res/baseline-error_outline-24px.svg"
            }

            // Stop showing the spinner and show the image instead
            showSpinner = false
        }
    }

    NavigableDialog {
        id: renamePcDialog
        property string label: qsTr("Enter the new name for this PC:")
        property string originalName
        property int pcIndex : -1;

        standardButtons: Dialog.Ok | Dialog.Cancel

        onOpened: {
            // Force keyboard focus on the textbox so keyboard navigation works
            editText.forceActiveFocus()
        }

        onClosed: {
            editText.clear()
        }

        onAccepted: {
            if (editText.text) {
                computerModel.renameComputer(pcIndex, editText.text)
            }
        }

        ColumnLayout {
            Label {
                text: renamePcDialog.label
                font.bold: true
            }

            TextField {
                id: editText
                placeholderText: renamePcDialog.originalName
                Layout.fillWidth: true
                focus: true

                Keys.onReturnPressed: {
                    renamePcDialog.accept()
                }

                Keys.onEnterPressed: {
                    renamePcDialog.accept()
                }
            }
        }
    }

    NavigableDialog {
        id: showPcDetailsDialog
        property string pcDetails : "";
        title: qsTr("Computer Details")
        standardButtons: Dialog.Ok
        
        // Make the dialog larger
        implicitWidth: 600
        implicitHeight: 500
        
            ScrollView {
            id: detailsScrollView
            anchors.fill: parent
            anchors.margins: 8  // Slightly larger margin for better appearance
            clip: true
            
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            ScrollBar.horizontal.policy: ScrollBar.AsNeeded
            
            // Ensure scrollbars stay within bounds
            ScrollBar.vertical.width: 12
            ScrollBar.horizontal.height: 12
            
            TextArea {
                id: detailsLabel
                text: showPcDetailsDialog.pcDetails
                wrapMode: Text.Wrap
                selectByMouse: true
                readOnly: true
                font.family: "SF Pro Display, Segoe UI, system-ui, Arial"
                font.pixelSize: 14  // Slightly larger for better readability
                font.weight: Font.Normal
                textFormat: Text.PlainText  // Use plain text to maintain transparent background
                
                // Use default text color for dark theme compatibility
                // Enhanced padding for better spacing
                padding: 20
                
                // Remove white border - use transparent background
                background: Rectangle {
                    color: "transparent"
                    border.width: 0
                }
                
                // Allow the text to expand naturally within the scroll area
                width: Math.max(detailsScrollView.availableWidth, implicitWidth)
                
                Keys.onReturnPressed: {
                    showPcDetailsDialog.accept()
                }

                Keys.onEnterPressed: {
                    showPcDetailsDialog.accept()
                }

                Keys.onEscapePressed: {
                    showPcDetailsDialog.reject()
                }
            }
        }
    }

    // Receive stage1Completed from ComputerManager (via ComputerModel) and
    // flip the dialog into "ready to continue" mode.
    Connections {
        target: computerModel
        function onOtpStage1Completed() {
            otpPairDialog.stage1Complete = true
        }
    }

    NavigableDialog {
        id: otpPairDialog
        property int computerIndex: -1
        property string computerName: computerIndex >= 0 ? (computerModel.data(computerModel.index(computerIndex, 0), ComputerModel.NameRole) || "") : ""
        property string generatedPin: ""
        // Pairing flow (standard Moonlight, no otpauth extension):
        //   1. Dialog opens → client sends getservercert with a 2-minute timeout.
        //      Vibepollo holds the HTTP connection open until the user submits the
        //      "Pair Client" web form with the PIN (same mechanism as Sunshine).
        //   2. User enters PIN + device name in Vibepollo's web UI → submits.
        //      Vibepollo stores the cipher key and unblocks the HTTP response.
        //   3. Client receives paired=1+plaincert → fires phases 2-4 immediately.
        //      Vibepollo already has the cipher key → challenge succeeds.
        //   4. Dialog closes automatically when pairing completes.

        title: qsTr("Pairing — %1").arg(otpPairDialog.computerName)
        standardButtons: Dialog.Cancel
        modal: true
        closePolicy: Popup.CloseOnEscape

        onOpened: {
            var n = Math.floor(Math.random() * 10000)
            generatedPin = ("000" + n).slice(-4)
            // Send getservercert — Vibepollo holds the connection open until the
            // user submits the "Pair Client" form. Phases 2-4 fire automatically.
            computerModel.pairComputerWithOTP(computerIndex, generatedPin, "")
        }

        onRejected: {
            // FIXME: interrupt in-progress pairing if the API ever exposes it
        }

        ColumnLayout {
            width: parent.width
            spacing: 12

            // ── PIN display ──────────────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Label {
                    text: qsTr("Enter this PIN on your host PC:")
                    font.bold: true
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: pinLabel.implicitHeight + 16
                    color: Theme.surface
                    radius: 6
                    border.color: Theme.accent
                    border.width: 2

                    Label {
                        id: pinLabel
                        anchors.centerIn: parent
                        text: otpPairDialog.generatedPin
                        font.pointSize: 36
                        font.bold: true
                        font.letterSpacing: 12
                        color: Theme.accent
                    }
                }
            }

            // ── Instructions ─────────────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Label {
                    text: qsTr("Steps:")
                    font.bold: true
                }
                Label {
                    text: qsTr("1.  On %1 — click the\n    \"Incoming Pairing Request\" notification.").arg(otpPairDialog.computerName)
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                }
                Label {
                    text: qsTr("2.  In Vibepollo web UI → \"Pair Client\" section:")
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                }
                Label {
                    text: qsTr("       PIN: %1\n       Device name: anything (e.g. LegionGo)\n       Click Submit").arg(otpPairDialog.generatedPin)
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    font.bold: true
                }
                Label {
                    text: qsTr("3.  This dialog closes automatically.")
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                }
            }

            Label {
                text: qsTr("Waiting for PIN entry on host… (up to 2 minutes)")
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Theme.textTertiary
                font.pointSize: 9
            }
        }
    }
    
    NavigableMessageDialog {
        id: otpProgressDialog
        title: qsTr("OTP Pairing in Progress")
        text: qsTr("Pairing with Apollo server...\n\nThis may take a few seconds.")
        standardButtons: Dialog.NoButton
        modal: true
        closePolicy: Popup.NoAutoClose
        showSpinner: true
        
        // The dialog will be closed automatically when pairing completes
        // via the pairingComplete() function
    }

}
