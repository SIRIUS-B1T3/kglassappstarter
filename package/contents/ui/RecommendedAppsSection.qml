import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQml
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

// Özgün "Önerilenler" bölümü: sık/yakın zamanda kullanılan uygulamalardan bağlamsal öneriler sunar
// ("Son Kullanılanlar" dosya geçmişinden tamamen bağımsızdır)
ColumnLayout {
    id: recAppsRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    spacing: 6
    visible: recAppsModel.count > 0

    function rebuildRecommended() {
        recAppsModel.clear()
        const maxItems = Math.max(2, Math.min(6, Math.floor(width / 150) * 2))
        for (let i = 0; i < recCache.count && recAppsModel.count < maxItems; i++) {
            const entry = recCache.objectAt(i)
            if (!entry || !entry.title) continue
            // Sabitlenen uygulamalarda zaten varsa önerilerde tekrarlama (yeterli öneri kalıyorsa)
            if (entry.favoriteId && plasmoidRoot.favoritesModel.isFavorite(entry.favoriteId) && recCache.count > maxItems) {
                continue
            }
            recAppsModel.append({
                sourceRow: entry.sourceRow,
                title: entry.title,
                subtitle: entry.subtitle || i18n("Önerilen uygulama"),
                favoriteId: entry.favoriteId
            })
        }
    }

    onWidthChanged: recTimer.restart()

    Timer {
        id: recTimer
        interval: 30
        repeat: false
        onTriggered: recAppsRoot.rebuildRecommended()
    }

    Instantiator {
        id: recCache
        model: plasmoidRoot.recentAppsModel
        delegate: QtObject {
            required property int index
            required property var model
            readonly property int sourceRow: index
            readonly property string title: model.display || ""
            readonly property string subtitle: model.description || ""
            readonly property string favoriteId: model.favoriteId || ""
            readonly property var icon: model.decoration
        }
        onObjectAdded: recTimer.restart()
        onObjectRemoved: recTimer.restart()
    }

    ListModel {
        id: recAppsModel
    }

    QQC2.Label {
        Layout.fillWidth: true
        text: i18n("Önerilenler")
        font.pixelSize: 14
        font.weight: Font.DemiBold
        color: fullRoot.primaryText
    }

    GridLayout {
        Layout.fillWidth: true
        columns: Math.max(2, Math.floor(recAppsRoot.width / 195))
        columnSpacing: 8
        rowSpacing: 6

        Repeater {
            model: recAppsModel

            delegate: Rectangle {
                id: recCard
                required property int sourceRow
                required property string title
                required property string subtitle
                required property string favoriteId

                readonly property var iconSource: {
                    const obj = (sourceRow >= 0 && sourceRow < recCache.count) ? recCache.objectAt(sourceRow) : null
                    return (obj && obj.icon) ? obj.icon : "application-x-executable"
                }

                Layout.fillWidth: true
                implicitHeight: 42
                radius: 11
                antialiasing: true
                color: recMouse.containsMouse ? fullRoot.itemHoverBg : fullRoot.pillBg
                border.width: 1
                border.color: fullRoot.pillBorder

                Accessible.role: Accessible.Button
                Accessible.name: title

                scale: recMouse.pressed ? 0.97 : 1.0
                Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
                Behavior on scale { NumberAnimation { duration: fullRoot.animMicro; easing.type: Easing.OutCubic } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    spacing: 9

                    Kirigami.Icon {
                        implicitWidth: 24
                        implicitHeight: 24
                        source: recCard.iconSource
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        QQC2.Label {
                            Layout.fillWidth: true
                            text: recCard.title
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: fullRoot.primaryText
                            elide: Text.ElideRight
                        }

                        QQC2.Label {
                            Layout.fillWidth: true
                            text: recCard.subtitle
                            font.pixelSize: 10
                            color: fullRoot.secondaryText
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    id: recMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        mouse.accepted = true
                        if (mouse.button === Qt.LeftButton) {
                            plasmoidRoot.recentAppsModel.trigger(recCard.sourceRow, "", null)
                            plasmoidRoot.closeLauncher()
                        } else if (mouse.button === Qt.RightButton) {
                            const pinned = recCard.favoriteId.length > 0 && plasmoidRoot.favoritesModel.isFavorite(recCard.favoriteId)
                            const items = [
                                {
                                    text: i18n("Aç"),
                                    icon: "system-run",
                                    callback: function () {
                                        plasmoidRoot.recentAppsModel.trigger(recCard.sourceRow, "", null)
                                        plasmoidRoot.closeLauncher()
                                    }
                                }
                            ]
                            if (recCard.favoriteId.length > 0) {
                                items.push({
                                    text: pinned ? i18n("Uygulamalardan Kaldır") : i18n("Uygulamalara Sabitle"),
                                    icon: pinned ? "window-unpin" : "pin",
                                    callback: function () {
                                        if (pinned) plasmoidRoot.favoritesModel.removeFavorite(recCard.favoriteId)
                                        else plasmoidRoot.favoritesModel.addFavorite(recCard.favoriteId, -1)
                                    }
                                })
                            }
                            fullRoot.showGlassMenu(recCard, items, true)
                        }
                    }
                }
            }
        }
    }
}
