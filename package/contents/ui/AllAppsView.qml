import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: allAppsRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    signal backRequested()

    spacing: 12

    // Header: Tüm Uygulamalar + < Geri button
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 2

        QQC2.Label {
            text: i18n("Tüm Uygulamalar")
            font.pixelSize: 15
            font.weight: Font.DemiBold
            color: fullRoot.primaryText
            Layout.fillWidth: true
        }

        Rectangle {
            implicitWidth: backBtnRow.implicitWidth + 22
            implicitHeight: 30
            radius: 10
            color: backMouse.containsMouse ? fullRoot.pillHoverBg : fullRoot.pillBg
            border.width: 1
            border.color: fullRoot.pillBorder

            Behavior on color { ColorAnimation { duration: 120 } }

            RowLayout {
                id: backBtnRow
                anchors.centerIn: parent
                spacing: 4

                Kirigami.Icon {
                    source: "arrow-left"
                    implicitWidth: 12
                    implicitHeight: 12
                    color: fullRoot.secondaryText
                }

                QQC2.Label {
                    text: i18n("Geri")
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: fullRoot.primaryText
                }
            }

            MouseArea {
                id: backMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: allAppsRoot.backRequested()
            }
        }
    }

    // Scrollable 4-column grid of all installed applications
    GridView {
        id: allAppsGrid
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        readonly property int columns: 4
        cellWidth: Math.floor(width / columns)
        cellHeight: 86

        model: plasmoidRoot.allAppsModel

        QQC2.ScrollBar.vertical: QQC2.ScrollBar {
            policy: QQC2.ScrollBar.AsNeeded
        }

        delegate: Item {
            id: appTile
            width: allAppsGrid.cellWidth
            height: allAppsGrid.cellHeight

            required property int index
            required property var model

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: 14
                color: appMouse.pressed
                       ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.16)
                       : (appMouse.containsMouse ? fullRoot.itemHoverBg : "transparent")
                scale: appMouse.pressed ? 0.96 : (appMouse.containsMouse ? 1.03 : 1.0)

                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 6

                    Kirigami.Icon {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 40
                        implicitHeight: 40
                        source: appTile.model.decoration || "application-x-executable"
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: appTile.model.display || ""
                        font.pixelSize: 11.5
                        font.weight: Font.Medium
                        color: fullRoot.primaryText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }

                MouseArea {
                    id: appMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor

                    onClicked: (mouse) => {
                        if (mouse.button === Qt.LeftButton) {
                            plasmoidRoot.allAppsModel.trigger(appTile.index, "", null)
                            plasmoidRoot.closeLauncher()
                        } else if (mouse.button === Qt.RightButton) {
                            appMenu.popup()
                        }
                    }
                }

                QQC2.Menu {
                    id: appMenu

                    QQC2.MenuItem {
                        text: i18n("Aç")
                        icon.name: "system-run"
                        onTriggered: {
                            plasmoidRoot.allAppsModel.trigger(appTile.index, "", null)
                            plasmoidRoot.closeLauncher()
                        }
                    }

                    QQC2.MenuItem {
                        readonly property string favId: appTile.model.favoriteId || ""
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
