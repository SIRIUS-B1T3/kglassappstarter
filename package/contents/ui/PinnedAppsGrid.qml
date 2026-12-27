import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: gridRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    // Use user's pinned favorites; fall back to popular/all apps if none are pinned yet
    readonly property var activeModel: {
        if (plasmoidRoot.favoritesModel.count > 0) {
            return plasmoidRoot.favoritesModel
        }
        if (plasmoidRoot.recentAppsModel.count > 0) {
            return plasmoidRoot.recentAppsModel
        }
        return plasmoidRoot.allAppsModel
    }

    readonly property bool isFavoritesSource: plasmoidRoot.favoritesModel.count > 0
    readonly property int maxVisibleItems: Math.max(4, Plasmoid.configuration.maxPinnedApps)

    GridView {
        id: appGrid
        anchors.fill: parent
        clip: true
        interactive: count > 12
        boundsBehavior: Flickable.StopAtBounds

        readonly property int columns: 4
        cellWidth: Math.floor(width / columns)
        cellHeight: 86

        model: gridRoot.activeModel

        delegate: Item {
            id: tileWrapper
            width: appGrid.cellWidth
            height: appGrid.cellHeight
            visible: index < gridRoot.maxVisibleItems

            required property int index
            required property var model

            Rectangle {
                id: tileBg
                anchors.fill: parent
                anchors.margins: 4
                radius: 14
                color: tileMouse.pressed
                       ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.16)
                       : (tileMouse.containsMouse ? fullRoot.itemHoverBg : "transparent")
                scale: tileMouse.pressed ? 0.96 : (tileMouse.containsMouse ? 1.03 : 1.0)

                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 6

                    Kirigami.Icon {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 42
                        implicitHeight: 42
                        source: tileWrapper.model.decoration || "application-x-executable"
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: tileWrapper.model.display || ""
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: fullRoot.primaryText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }

                MouseArea {
                    id: tileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor

                    onClicked: (mouse) => {
                        if (mouse.button === Qt.LeftButton) {
                            gridRoot.activeModel.trigger(tileWrapper.index, "", null)
                            plasmoidRoot.closeLauncher()
                        } else if (mouse.button === Qt.RightButton) {
                            contextMenu.popup()
                        }
                    }
                }

                QQC2.Menu {
                    id: contextMenu

                    QQC2.MenuItem {
                        text: i18n("Aç")
                        icon.name: "system-run"
                        onTriggered: {
                            gridRoot.activeModel.trigger(tileWrapper.index, "", null)
                            plasmoidRoot.closeLauncher()
                        }
                    }

                    QQC2.MenuItem {
                        readonly property string favId: tileWrapper.model.favoriteId || ""
                        readonly property bool pinned: favId.length > 0 && plasmoidRoot.favoritesModel.isFavorite(favId)
                        visible: favId.length > 0
                        text: pinned ? i18n("Önerilenlerden Kaldır") : i18n("Önerilenlere Sabitle")
                        icon.name: pinned ? "window-unpin" : "pin"
                        onTriggered: {
                            if (pinned) {
                                plasmoidRoot.favoritesModel.removeFavorite(favId)
                            } else {
                                plasmoidRoot.favoritesModel.addFavorite(favId, -1)
                            }
                        }
                    }
                }
            }
        }
    }
}
