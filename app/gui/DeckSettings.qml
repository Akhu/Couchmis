import QtQuick 2.12
import QtQuick.Controls 2.5
import StreamingPreferences 1.0
import Vibemis.Redesign 1.0

Column {
    id: panel
    spacing: 6
    signal back()
    property var config: StreamingPreferences.deckSettings()
    property var link: ({})
    property bool tv: false
    property string prefix: tv ? "tv" : "portable"
    property string target: config.useTV ? "tv" : "portable"
    property var labels: [qsTr("Mode"), qsTr("Reconnect on display change"), qsTr("Edit profile"),
                          qsTr("Resolution"), qsTr("Frame rate"), qsTr("Bitrate"), qsTr("Local session logs")]
    property var modes: [qsTr("Automatic"), qsTr("Handheld"), "TV", qsTr("Standard video settings")]
    property var toggle: [qsTr("Off"), qsTr("On")]
    property var values: [modes[config.mode], toggle[config.reconnect], tv ? "TV" : qsTr("Handheld"),
                          config.sizes[config[prefix+"Size"]], config.rates[config[prefix+"Rate"]] + " fps",
                          config[prefix+"Mbps"] + " Mbps", toggle[config.logging]]
    function change(i, delta) {
        if (i === 2) { tv = !tv; return }
        var key = ["mode","reconnect","",prefix+"Size",prefix+"Rate",prefix+"Mbps","logging"][i]
        var limit = [4,2,0,config.sizes.length,config.rates.length,0,2][i]
        var n = i === 5 ? Math.max(5,Math.min(150,config[key]+delta*5)) : (config[key]+limit+delta)%limit
        if (StreamingPreferences.setDeckValue(key,n)) config = StreamingPreferences.deckSettings()
    }
    Timer {
        interval: 2000
        repeat: true
        running: panel.visible
        triggeredOnStart: true
        onTriggered: {
            panel.config = StreamingPreferences.deckSettings()
            panel.link = StreamingPreferences.deckNetwork()
        }
    }
    Text {
        color: VbTokens.accent
        font.pixelSize: 18
        text: (config.external ? qsTr("External display") : qsTr("Internal display")) + "   →   " +
              (config.mode === 3 ? modes[3] : modes[config.useTV ? 2 : 1] + "   ·   " +
               config.sizes[config[target+"Size"]] + "   ·   " + config.rates[config[target+"Rate"]] +
               " fps   ·   " + config[target+"Mbps"] + " Mbps")
    }
    Repeater {
        id: rows
        model: 7
        delegate: Button {
            id: row
            width: panel.width
            height: 45
            activeFocusOnTab: true
            Accessible.name: panel.labels[index] + " " + panel.values[index]
            onClicked: panel.change(index,1)
            background: Rectangle {
                radius: 8
                color: row.activeFocus ? "#173943" : "#1d2431"
                border.color: row.activeFocus || row.hovered ? VbTokens.accent : "transparent"
                border.width: 2
            }
            contentItem: Item {
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 10
                    text: panel.labels[index]
                    color: VbTokens.text
                    font.pixelSize: 18
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    text: "‹   " + panel.values[index] + "   ›"
                    color: VbTokens.accent
                    font.pixelSize: 18
                }
            }
            Keys.onPressed: function(event) {
                var k = event.key
                if (k === Qt.Key_Left || k === Qt.Key_Right) panel.change(index,k === Qt.Key_Left ? -1 : 1)
                else if (k === Qt.Key_Escape || k === Qt.Key_Back) panel.back()
                else if ([Qt.Key_Up,Qt.Key_Down,Qt.Key_Tab,Qt.Key_Backtab].indexOf(k) >= 0) {
                    var up = k === Qt.Key_Up || k === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier)
                    rows.itemAt((index + (up ? 6 : 1)) % 7).forceActiveFocus()
                } else return
                event.accepted = true
            }
        }
    }
    Text {
        color: VbTokens.text
        font.pixelSize: 17
        text: link.channel ? [link.wifi || "Wi-Fi", link.band, qsTr("Channel") + " " + link.channel,
              link.signal_dbm !== undefined ? link.signal_dbm + " dBm" : "—",
              "↓ " + (link.rx_mbps || "—") + "   ↑ " + (link.tx_mbps || "—") + " Mbps"].join("   ·   ")
              : qsTr("Wi-Fi metrics unavailable")
    }
    Text {
        color: "#b2bfd1"
        font.pixelSize: 16
        property var last: panel.link.last
        text: last && last.rtp_received !== undefined ?
              qsTr("Last stream") + "   ·   " + qsTr("Missing RTP") + " " + last.rtp_missing + " / " +
              (last.rtp_received + last.rtp_missing) + "   ·   " + qsTr("Frame gaps") + " " + last.frame_gaps +
              "   ·   RTT " + (last.rtt_ms === undefined ? "—" : last.rtt_ms + " ms")
              : qsTr("← → Adjust    ·    B Back    ·    Logs stay on this device (20 sessions)")
    }
}
