import QtQuick 2.0
import QtQuick.Controls 2.5
import Vibemis.Redesign 1.0

Dialog {
    modal: true
    anchors.centerIn: Overlay.overlay

    // Dim with the theme scrim; Material's default dim washes the dark theme out to grey.
    Overlay.modal: Rectangle {
        color: VbTokens.scrim
        Behavior on opacity { NumberAnimation { duration: VbTokens.motionOverlayIn; easing.type: VbTokens.easeOutStrong } }
    }

    onClosed: {
        // We must force focus back to the last item. If we don't,
        // gamepad and keyboard navigation will break after a
        // dialog appears.
        stackView.forceActiveFocus()
    }
}
