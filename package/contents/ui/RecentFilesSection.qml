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

    function openDocMenu(anchorItem, rowIndex, modelData) {
        const items = [
            {
                text: i18n("Aç"),
                icon: "document-open",
                callback: function () {
                    plasmoidRoot.recentDocsModel.trigger(rowIndex, "", null)
                    plasmoidRoot.closeLauncher()
                }
            }
        ]

        const docUrl = modelData.url ? String(modelData.url) : ""
        if (docUrl.length > 0) {
            items.push({
                text: i18n("Konumu Kopyala"),
                icon: "edit-copy",
                callback: function () {
                    plasmoidRoot.copyToClipboard(docUrl)
                    fullRoot.showToast(i18n("Dosya konumu panoya kopyalandı"), "edit-copy")
                }
            })
        }

        // Yerel KDE RecentUsageModel eylemleri (Klasörde Göster, Geçmişten Kaldır, Tüm Geçmişi Temizle)
        const nativeActions = modelData.actionList
        if (nativeActions && nativeActions.length > 0) {
            items.push({ separator: true })
            for (let i = 0; i < nativeActions.length; i++) {
                const act = nativeActions[i]
                if (!act) continue
                if (act.type === "separator") {
                    items.push({ separator: true })
                    continue
                }
                const aId = act.actionId || ""
                const aArg = act.actionArgument
                items.push({
                    text: act.text || "",
                    icon: act.icon || "",
                    callback: function () {
                        plasmoidRoot.recentDocsModel.trigger(rowIndex, aId, aArg)
                        if (aId.indexOf("forget") === -1) {
                            plasmoidRoot.closeLauncher()
                        }
                    }
                })
            }
        }

        fullRoot.showGlassMenu(anchorItem, items, true)
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 2
        Layout.bottomMargin: 2

        QQC2.Label {
            Layout.fillWidth: true
            text: Plasmoid.configuration.recentOrdering === 1
                  ? i18n("Sık Kullanılanlar")
                  : i18n("Son Kullanılanlar")
            font.pixelSize: 14
            font.weight: Font.DemiBold
            color: fullRoot.primaryText
        }
    }

    // Subtle empty state when no recent documents exist yet
    QQC2.Label {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.bottomMargin: 4
        visible: plasmoidRoot.recentDocsModel.count === 0
        text: i18n("Henüz son kullanılan dosya yok")
        font.pixelSize: 12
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
            antialiasing: true
            visible: index < recentRoot.maxDocs
            color: docMouse.containsMouse || moreMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"

            required property int index
            required property var model

            Accessible.role: Accessible.ListItem
            Accessible.name: docRow.model.display || ""

            Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 6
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

                // Hover bağlam menüsü düğmesi (yumuşak solma + ölçek)
                Rectangle {
                    id: moreBtn
                    implicitWidth: 24
                    implicitHeight: 24
                    radius: 8
                    antialiasing: true
                    opacity: docMouse.containsMouse || moreMouse.containsMouse ? 1.0 : 0.0
                    scale: docMouse.containsMouse || moreMouse.containsMouse ? 1.0 : 0.80
                    visible: opacity > 0.01
                    color: moreMouse.containsMouse ? fullRoot.pillHoverBg : "transparent"

                    Behavior on opacity { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        source: "overflow-menu"
                        implicitWidth: 14
                        implicitHeight: 14
                        color: fullRoot.secondaryText
                    }

                    MouseArea {
                        id: moreMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: recentRoot.openDocMenu(moreBtn, docRow.index, docRow.model)
                    }
                }
            }

            MouseArea {
                id: docMouse
                anchors.fill: parent
                anchors.rightMargin: moreBtn.visible ? 30 : 0
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: (mouse) => {
                    if (mouse.button === Qt.LeftButton) {
                        plasmoidRoot.recentDocsModel.trigger(docRow.index, "", null)
                        plasmoidRoot.closeLauncher()
                    } else if (mouse.button === Qt.RightButton) {
                        recentRoot.openDocMenu(docRow, docRow.index, docRow.model)
                    }
                }
            }
        }
    }
}
