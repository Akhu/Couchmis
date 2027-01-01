import QtQuick 2.12
import QtQuick.Controls 2.5
import SystemProperties 1.0
import StreamingPreferences 1.0
import SdlGamepadKeyNavigation 1.0
import Vibemis.Redesign 1.0

Column {
    id: panel
    spacing: 6
    signal back()
    property var config: StreamingPreferences.deckSettings()
    property var link: ({})
    readonly property bool mac: SystemProperties.displayServer === "macOS"
    readonly property bool windows: SystemProperties.displayServer === "Windows"
    property bool tv: false
    property string prefix: tv ? "tv" : "portable"
    property string target: config.useTV ? "tv" : "portable"
    readonly property var labels: tv ?
        [qsTr("Display profile"), qsTr("Reconnect on display change"), qsTr("TV resolution"), qsTr("TV frame rate"), qsTr("TV bitrate")] :
        mac ? [qsTr("Display profile"), qsTr("Mac resolution"), qsTr("Mac frame rate"), qsTr("Mac bitrate"), qsTr("Local session logs")] :
        [qsTr("Display profile"), qsTr("Handheld resolution"), qsTr("Handheld frame rate"), qsTr("Handheld bitrate"), qsTr("Local session logs")]
    readonly property var modes: [qsTr("Automatic"), mac ? qsTr("Mac") : qsTr("Handheld"), qsTr("Always TV"), qsTr("Standard video settings")]
    readonly property var toggle: [qsTr("Off"), qsTr("On")]
    readonly property var keys: tv ? ["mode","reconnect","tvSize","tvRate","tvMbps"] :
                                     ["mode","portableSize","portableRate","portableMbps","logging"]
    function value(key) {
        if (key === "mode") return modes[config.mode]
        if (key === "reconnect" || key === "logging") return toggle[config[key]]
        if (key === prefix+"Size") return config.sizes[config[key]]
        if (key === prefix+"Rate") return config.rates[config[key]] + " fps"
        return config[key] + " Mbps"
    }
    function change(i, delta) {
        var key = keys[i]
        var limit = key === "mode" ? modes.length : key === prefix+"Size" ? config.sizes.length :
                    key === prefix+"Rate" ? config.rates.length : 2
        var n = key === prefix+"Mbps" ? Math.max(5,Math.min(150,config[key]+delta*5)) : (config[key]+limit+delta)%limit
        if (StreamingPreferences.setDeckValue(key,n)) config = StreamingPreferences.deckSettings()
    }
    Timer {
        interval: 2000
        repeat: true
        running: panel.visible
        triggeredOnStart: true
        onTriggered: {
            panel.config = StreamingPreferences.deckSettings()
            if (!panel.tv) panel.link = StreamingPreferences.deckNetwork()
        }
    }
    Text {
        color: VbTokens.accent
        font.pixelSize: VbTokens.typeMeta
        text: (config.external ? qsTr("External display") : qsTr("Internal display")) + "   →   " +
              (config.mode === 3 ? modes[3] : (config.useTV ? "TV" : modes[1]) + "   ·   " +
               config.sizes[config[target+"Size"]] + "   ·   " + config.rates[config[target+"Rate"]] +
               " fps   ·   " + config[target+"Mbps"] + " Mbps")
    }
    Repeater {
        id: rows
        model: panel.keys.length
        delegate: Button {
            id: row
            width: panel.width
            height: VbTokens.rowH
            activeFocusOnTab: true
            Accessible.name: panel.labels[index] + " " + panel.value(panel.keys[index])
            onClicked: panel.change(index,1)
            background: Rectangle {
                radius: VbTokens.radiusRow
                color: row.activeFocus ? VbTokens.focusBg : (row.hovered ? VbTokens.surface2 : VbTokens.surface)
                Behavior on color { ColorAnimation { duration: VbTokens.motionFocus; easing.type: VbTokens.easeOut } }
            }
            contentItem: Item {
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: VbTokens.px(24)
                    text: panel.labels[index]
                    color: row.activeFocus ? VbTokens.focusInk : VbTokens.ink
                    font.family: VbTokens.fontText
                    font.weight: Font.Medium
                    font.pixelSize: VbTokens.typeRow
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: VbTokens.px(24)
                    text: "‹   " + panel.value(panel.keys[index]) + "   ›"
                    color: row.activeFocus ? VbTokens.focusInk : VbTokens.ink2
                    font.family: VbTokens.fontText
                    font.pixelSize: VbTokens.typeMeta
                }
            }
            Keys.onPressed: function(event) {
                var k = event.key
                if (k === Qt.Key_Left || k === Qt.Key_Right) panel.change(index,k === Qt.Key_Left ? -1 : 1)
                else if (k === Qt.Key_Escape || k === Qt.Key_Back) panel.back()
                else if ([Qt.Key_Up,Qt.Key_Down,Qt.Key_Tab,Qt.Key_Backtab].indexOf(k) >= 0) {
                    var up = k === Qt.Key_Up || k === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier)
                    rows.itemAt((index + (up ? rows.count - 1 : 1)) % rows.count).forceActiveFocus()
                } else return
                event.accepted = true
            }
        }
    }
    Text {
        visible: panel.tv
        width: panel.width
        wrapMode: Text.WordWrap
        font.pixelSize: VbTokens.typeMeta
        color: VbTokens.ink2
        text: config.mode === 0 ? qsTr("Automatic uses the TV profile when an external display is active. ") +
            (config.reconnect ? qsTr("After 3 seconds, Couchmis reconnects to the running game.") : qsTr("Changes apply on the next stream.")) :
            config.mode === 2 ? qsTr("The TV profile is forced, even without an external display.") :
            qsTr("Select Automatic or Always TV to use the TV settings above.")
    }
    Text {
        id: couchPad
        visible: panel.tv
        width: panel.width
        wrapMode: Text.WordWrap
        font.pixelSize: VbTokens.typeMeta
        color: VbTokens.accent
        Timer {
            interval: 150
            running: couchPad.visible
            triggeredOnStart: true
            repeat: true
            onTriggered: couchPad.text = qsTr("Test LT / RT") + "   ·   " + SdlGamepadKeyNavigation.controllerStatus()
        }
    }
    Text {
        visible: panel.tv
        color: VbTokens.ink2
        font.pixelSize: VbTokens.typeHelp
        text: windows ? qsTr("Use Gamepad mode or connect a controller in Windows Bluetooth settings.") :
              mac ? qsTr("Connect via USB or System Settings → Bluetooth. Test both triggers above.") :
              qsTr("Pair a controller in Steam → Settings → Bluetooth. Set game resolution to Native for 4K.")
    }
    Text {
        visible: !panel.tv && !panel.mac && !panel.windows
        color: VbTokens.text
        font.pixelSize: VbTokens.typeMeta
        text: link.channel ? [link.wifi || "Wi-Fi", link.band, qsTr("Channel") + " " + link.channel,
              link.signal_dbm !== undefined ? link.signal_dbm + " dBm" : "—",
              "↓ " + (link.rx_mbps || "—") + "   ↑ " + (link.tx_mbps || "—") + " Mbps"].join("   ·   ")
              : qsTr("Wi-Fi metrics unavailable")
    }
    Text {
        color: VbTokens.ink2
        font.pixelSize: VbTokens.typeHelp
        visible: !panel.tv
        property var last: panel.link.last
        text: last && last.rtp_received !== undefined ?
              qsTr("Last stream") + "   ·   " + qsTr("Missing RTP") + " " + last.rtp_missing + " / " +
              (last.rtp_received + last.rtp_missing) + "   ·   " + qsTr("Frame gaps") + " " + last.frame_gaps +
              "   ·   RTT " + (last.rtt_ms === undefined ? "—" : last.rtt_ms + " ms")
              : qsTr("← → Adjust    ·    B Back    ·    Logs stay on this device (20 sessions)")
    }
}
