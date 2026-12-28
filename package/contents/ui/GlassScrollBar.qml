import QtQuick
import QtQuick.Controls as QQC2

// Buzlu cam temasıyla uyumlu ince yarı saydam kaydırma çubuğu
QQC2.ScrollBar {
    id: bar

    required property Item fullRoot

    policy: QQC2.ScrollBar.AsNeeded
    hoverEnabled: true
    implicitWidth: orientation === Qt.Vertical ? 8 : 0
    implicitHeight: orientation === Qt.Horizontal ? 8 : 0

    background: Item {}

    contentItem: Rectangle {
        implicitWidth: bar.orientation === Qt.Vertical ? 5 : 24
        implicitHeight: bar.orientation === Qt.Horizontal ? 5 : 24
        radius: 3
        antialiasing: true
        color: bar.pressed || bar.hovered
               ? Qt.rgba(fullRoot.secondaryText.r, fullRoot.secondaryText.g, fullRoot.secondaryText.b, 0.58)
               : Qt.rgba(fullRoot.secondaryText.r, fullRoot.secondaryText.g, fullRoot.secondaryText.b, 0.30)
        opacity: bar.active || bar.hovered || bar.pressed ? 1.0 : 0.0

        Behavior on opacity { NumberAnimation { duration: fullRoot.animStd } }
        Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
    }
}
