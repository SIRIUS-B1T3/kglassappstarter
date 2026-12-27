import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: recentRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    readonly property int maxDocs: Math.max(1, Plasmoid.configuration.maxRecentFiles)

    spacing: 6

    QQC2.Label {
        Layout.fillWidth: true
        Layout.topMargin: 2
        Layout.bottomMargin: 2
        text: i18n("Son Kullanılanlar")
        font.pixelSize: 14.5
        font.weight: Font.DemiBold
        color: fullRoot.primaryText
    }

    // Subtle empty state when no recent documents exist yet
    QQC2.Label {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.bottomMargin: 4
        visible: plasmoidRoot.recentDocsModel.count === 0
        text: i18n("Henüz son kullanılan dosya yok")
        font.pixelSize: 12.5
        color: fullRoot.secondaryText
        opacity: 0.8
    }

    Repeater {
        model: plasmoidRoot.recentDocsModel

        delegate: Rectangle {
            id: docRow
            Layout.fillWidth: true
            implicitHeight: 34
            radius: 10
            visible: index < recentRoot.maxDocs
            color: docMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"

            required property int index
            required property var model

            Behavior on color { ColorAnimation { duration: 100 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 8
                spacing: 10

                Kirigami.Icon {
                    implicitWidth: 22
                    implicitHeight: 22
                    source: docRow.model.decoration || "text-x-generic"
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    text: docRow.model.display || ""
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    color: fullRoot.primaryText
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: docMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    plasmoidRoot.recentDocsModel.trigger(docRow.index, "", null)
                    plasmoidRoot.closeLauncher()
                }
            }
        }
    }
}
