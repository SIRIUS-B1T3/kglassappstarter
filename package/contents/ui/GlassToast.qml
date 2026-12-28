import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Tekil buzlu cam alt bildirim (Toast) bileşeni — 2 sn sonra kendiliğinden kapanır
Item {
    id: toastRoot

    required property Item fullRoot

    property string message: ""
    property string iconName: "dialog-ok-apply"
    property bool showing: false

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 64
    height: toastPill.implicitHeight
    z: 85
    visible: toastPill.opacity > 0.01

    function show(text, icon) {
        if (!text || String(text).trim().length === 0) return
        message = String(text)
        iconName = icon || "dialog-ok-apply"
        showing = true
        hideTimer.restart()
    }

    function hide() {
        hideTimer.stop()
        showing = false
    }

    Timer {
        id: hideTimer
        interval: 2000
        repeat: false
        onTriggered: toastRoot.showing = false
    }

    Rectangle {
        id: toastPill
        anchors.horizontalCenter: parent.horizontalCenter
        implicitWidth: Math.min(parent.width - 36, contentRow.implicitWidth + 28)
        implicitHeight: 36
        radius: 18
        antialiasing: true
        opacity: toastRoot.showing ? 1.0 : 0.0
        transform: Translate {
            y: toastRoot.showing ? 0 : 10
            Behavior on y { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }

        color: fullRoot.isDarkGlass
               ? Qt.rgba(0.14, 0.17, 0.23, 0.94)
               : Qt.rgba(0.97, 0.98, 1.0, 0.96)
        border.width: 1
        border.color: Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.45)

        Accessible.role: Accessible.AlertMessage
        Accessible.name: toastRoot.message

        RowLayout {
            id: contentRow
            anchors.centerIn: parent
            width: Math.min(implicitWidth, toastPill.width - 24)
            spacing: 8

            Kirigami.Icon {
                implicitWidth: 16
                implicitHeight: 16
                source: toastRoot.iconName
                color: fullRoot.accentColor
            }

            QQC2.Label {
                Layout.fillWidth: true
                text: toastRoot.message
                font.pixelSize: 12
                font.weight: Font.Medium
                color: fullRoot.primaryText
                elide: Text.ElideRight
            }
        }
    }
}
