import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

// Sık kullanılan klasörler / Yerler hızlı erişim şeridi (Ev, İndirilenler, Belgeler, Masaüstü, Çöp)
RowLayout {
    id: placesRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    spacing: 6

    readonly property var placesList: [
        {
            label: i18n("Ev"),
            icon: "user-home",
            url: StandardPaths.writableLocation(StandardPaths.HomeLocation)
        },
        {
            label: i18n("İndirilenler"),
            icon: "folder-downloads",
            url: StandardPaths.writableLocation(StandardPaths.DownloadLocation)
        },
        {
            label: i18n("Belgeler"),
            icon: "folder-documents",
            url: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        },
        {
            label: i18n("Masaüstü"),
            icon: "user-desktop",
            url: StandardPaths.writableLocation(StandardPaths.DesktopLocation)
        },
        {
            label: i18n("Çöp"),
            icon: "user-trash",
            url: "trash:/"
        }
    ]

    Repeater {
        model: placesRoot.placesList

        delegate: Rectangle {
            id: placePill
            required property var modelData

            Layout.fillWidth: true
            implicitHeight: 30
            radius: 10
            antialiasing: true
            color: placeMouse.containsMouse ? fullRoot.pillHoverBg : fullRoot.pillBg
            border.width: 1
            border.color: fullRoot.pillBorder

            Accessible.role: Accessible.Button
            Accessible.name: modelData.label

            scale: placeMouse.pressed ? 0.96 : 1.0
            Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
            Behavior on scale { NumberAnimation { duration: fullRoot.animMicro; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 5
                width: Math.min(implicitWidth, parent.width - 10)

                Kirigami.Icon {
                    implicitWidth: 14
                    implicitHeight: 14
                    source: placePill.modelData.icon
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    text: placePill.modelData.label
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: fullRoot.primaryText
                    elide: Text.ElideRight
                    visible: placePill.width >= 66
                }
            }

            MouseArea {
                id: placeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const target = placePill.modelData.url
                    if (target && String(target).length > 0) {
                        Qt.openUrlExternally(target)
                        plasmoidRoot.closeLauncher()
                    }
                }
            }

            QQC2.ToolTip.visible: placeMouse.containsMouse && placePill.width < 66
            QQC2.ToolTip.text: placePill.modelData.label
        }
    }
}
