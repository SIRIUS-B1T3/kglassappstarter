import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

// Sürükle-bırak ile oluşturulan uygulama klasörlerini açan, dışarı sürükleyerek çıkarma ve renk özelleştirmeli buzlu cam katmanı
Item {
    id: folderOverlayRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    property string folderId: ""
    property string folderName: ""
    property string folderColor: ""
    property var folderApps: [] // [{ favoriteId, title, icon, sourceRow }]
    property bool draggingOutside: false
    property int dragFromIdx: -1
    property int dragOverIdx: -1

    readonly property bool isOpen: folderId.length > 0
    readonly property var accentPalette: ["", "#3B82F6", "#14B8A6", "#8B5CF6", "#F59E0B", "#EC4899"]

    signal renameRequested(string folderId, string newName)
    signal colorChangeRequested(string folderId, string colorHex)
    signal removeAppRequested(string folderId, string favoriteId)
    signal ungroupRequested(string folderId)
    signal reorderAppRequested(string folderId, int fromIndex, int toIndex)
    signal launchAppRequested(int sourceRow, string favoriteId)
    signal closeRequested()

    anchors.fill: parent
    visible: opacity > 0.01
    opacity: isOpen ? 1.0 : 0.0
    z: 40

    Behavior on opacity {
        NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic }
    }

    function openFolder(id, name, apps, colorHex, autoFocusName) {
        folderId = id || ""
        folderName = name || i18n("Yeni Klasör")
        folderColor = colorHex || ""
        folderApps = apps || []
        draggingOutside = false
        nameField.text = folderName
        if (autoFocusName) {
            Qt.callLater(function () {
                nameField.forceActiveFocus()
                nameField.selectAll()
            })
        }
    }

    function closeFolder() {
        if (folderId.length > 0 && nameField.text.trim().length > 0 && nameField.text.trim() !== folderName) {
            renameRequested(folderId, nameField.text.trim())
        }
        folderId = ""
        folderColor = ""
        folderApps = []
        draggingOutside = false
        closeRequested()
    }

    // Arka plan karartma / tıklayınca kapatma
    Rectangle {
        anchors.fill: parent
        radius: fullRoot.cardRadius
        color: Qt.rgba(0, 0, 0, fullRoot.isDarkGlass ? 0.36 : 0.16)

        MouseArea {
            anchors.fill: parent
            onClicked: folderOverlayRoot.closeFolder()
        }
    }

    // Klasör cam kartı
    Rectangle {
        id: folderCard
        anchors.centerIn: parent
        width: Math.min(parent.width - 44, 340)
        height: Math.min(parent.height - 80, Math.max(230, 102 + Math.ceil(Math.max(1, folderOverlayRoot.folderApps.length) / 3) * 86))
        radius: 18
        antialiasing: true
        scale: folderOverlayRoot.isOpen ? 1.0 : 0.92
        color: fullRoot.isDarkGlass
               ? Qt.rgba(0.13, 0.15, 0.20, 0.95)
               : Qt.rgba(0.96, 0.97, 0.99, 0.96)
        border.width: folderOverlayRoot.draggingOutside ? 2 : 1
        border.color: folderOverlayRoot.draggingOutside
                      ? Qt.rgba(0.92, 0.28, 0.28, 0.85)
                      : (folderOverlayRoot.folderColor.length > 0
                         ? Qt.alpha(Qt.color(folderOverlayRoot.folderColor), 0.55)
                         : fullRoot.outerBorderColor)

        Behavior on scale {
            NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic }
        }
        Behavior on border.color { ColorAnimation { duration: fullRoot.animFast } }

        // İç cam parlaklığı
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 17
            antialiasing: true
            color: "transparent"
            border.width: 1
            border.color: fullRoot.innerHighlightColor
        }

        // Kart içi tıklamaların arka plana sızmasını engelle
        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8

            // Düzenlenebilir klasör adı + kapat düğmesi
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                QQC2.TextField {
                    id: nameField
                    Layout.fillWidth: true
                    text: folderOverlayRoot.folderName
                    placeholderText: i18n("Klasör adı...")
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: fullRoot.primaryText
                    placeholderTextColor: fullRoot.secondaryText
                    background: Rectangle {
                        radius: 8
                        color: nameField.activeFocus ? fullRoot.pillBg : "transparent"
                        border.width: nameField.activeFocus ? 1 : 0
                        border.color: fullRoot.accentColor
                    }
                    onEditingFinished: {
                        const clean = text.trim()
                        if (clean.length > 0 && folderOverlayRoot.folderId.length > 0) {
                            folderOverlayRoot.folderName = clean
                            folderOverlayRoot.renameRequested(folderOverlayRoot.folderId, clean)
                        }
                    }
                    Keys.onEscapePressed: (event) => {
                        folderOverlayRoot.closeFolder()
                        event.accepted = true
                    }
                }

                // Hızlı Klasörü Dağıt düğmesi
                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: 14
                    antialiasing: true
                    color: ungroupMouse.containsMouse ? Qt.rgba(0.90, 0.25, 0.25, 0.22) : "transparent"
                    Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        source: "edit-delete"
                        implicitWidth: 14
                        implicitHeight: 14
                        color: ungroupMouse.containsMouse ? "#EF4444" : fullRoot.secondaryText
                    }

                    MouseArea {
                        id: ungroupMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: folderOverlayRoot.ungroupRequested(folderOverlayRoot.folderId)
                    }

                    QQC2.ToolTip.visible: ungroupMouse.containsMouse
                    QQC2.ToolTip.text: i18n("Klasörü Dağıt")
                }

                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: 14
                    antialiasing: true
                    color: closeMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        source: "window-close"
                        implicitWidth: 14
                        implicitHeight: 14
                        color: fullRoot.secondaryText
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: folderOverlayRoot.closeFolder()
                    }
                }
            }

            // Klasör vurgu rengi seçici + dışarı sürükle ipucu
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: folderOverlayRoot.accentPalette

                    delegate: Rectangle {
                        required property string modelData
                        readonly property bool isSelected: folderOverlayRoot.folderColor === modelData
                        implicitWidth: 16
                        implicitHeight: 16
                        radius: 8
                        antialiasing: true
                        color: modelData.length > 0 ? modelData : fullRoot.pillBg
                        border.width: isSelected ? 2 : 1
                        border.color: isSelected ? fullRoot.primaryText : fullRoot.outerBorderColor

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                folderOverlayRoot.folderColor = modelData
                                folderOverlayRoot.colorChangeRequested(folderOverlayRoot.folderId, modelData)
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                QQC2.Label {
                    text: folderOverlayRoot.draggingOutside
                          ? i18n("Klasörden çıkarmak için bırakın")
                          : i18n("Dışarı sürükleyip çıkarabilirsiniz")
                    font.pixelSize: 10
                    color: folderOverlayRoot.draggingOutside ? "#EF4444" : fullRoot.secondaryText
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: fullRoot.dividerColor
            }

            // Klasör içi uygulamalar ızgarası (dışarı sürükleyip çıkarma destekli)
            GridView {
                id: folderGrid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: Math.floor(width / 3)
                cellHeight: 84

                model: folderOverlayRoot.folderApps

                QQC2.ScrollBar.vertical: GlassScrollBar {
                    fullRoot: folderOverlayRoot.fullRoot
                }

                delegate: Item {
                    id: fItem
                    width: folderGrid.cellWidth
                    height: folderGrid.cellHeight

                    required property int index
                    required property var modelData

                    readonly property bool isReorderTarget: !folderOverlayRoot.draggingOutside
                        && folderOverlayRoot.dragFromIdx >= 0
                        && folderOverlayRoot.dragOverIdx === index
                        && folderOverlayRoot.dragFromIdx !== index

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 12
                        antialiasing: true
                        opacity: fMouse.dragging ? 0.50 : 1.0
                        color: fItem.isReorderTarget
                               ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.28 : 0.18)
                               : (fMouse.containsMouse ? fullRoot.itemHoverBg : "transparent")
                        border.width: fItem.isReorderTarget ? 2 : 0
                        border.color: fullRoot.accentColor
                        scale: fItem.isReorderTarget ? 1.06 : (fMouse.pressed ? 0.95 : (fMouse.containsMouse ? 1.03 : 1.0))

                        Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }
                        Behavior on scale { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: fullRoot.animMicro } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 4

                            Kirigami.Icon {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 38
                                implicitHeight: 38
                                source: fItem.modelData.icon || "application-x-executable"
                            }

                            QQC2.Label {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: fItem.modelData.title || ""
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: fullRoot.primaryText
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }

                        MouseArea {
                            id: fMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

                            property real pressX: 0
                            property real pressY: 0
                            property bool dragging: false

                            onPressed: (mouse) => {
                                if (mouse.button === Qt.LeftButton) {
                                    pressX = mouse.x
                                    pressY = mouse.y
                                    dragging = false
                                }
                            }

                            onPositionChanged: (mouse) => {
                                if (!(mouse.buttons & Qt.LeftButton)) return
                                if (!dragging && (Math.abs(mouse.x - pressX) > 10 || Math.abs(mouse.y - pressY) > 10)) {
                                    dragging = true
                                    folderOverlayRoot.dragFromIdx = fItem.index
                                    folderOverlayRoot.dragOverIdx = fItem.index
                                }
                                if (dragging) {
                                    const pt = fMouse.mapToItem(folderCard, mouse.x, mouse.y)
                                    const outside = (pt.x < -8 || pt.y < -8 || pt.x > folderCard.width + 8 || pt.y > folderCard.height + 8)
                                    folderOverlayRoot.draggingOutside = outside
                                    if (!outside) {
                                        const gPt = fMouse.mapToItem(folderGrid, mouse.x, mouse.y)
                                        const idx = folderGrid.indexAt(gPt.x + folderGrid.contentX, gPt.y + folderGrid.contentY)
                                        folderOverlayRoot.dragOverIdx = idx
                                    } else {
                                        folderOverlayRoot.dragOverIdx = -1
                                    }
                                }
                            }

                            onReleased: {
                                if (dragging) {
                                    const wasOutside = folderOverlayRoot.draggingOutside
                                    const fromI = folderOverlayRoot.dragFromIdx
                                    const toI = folderOverlayRoot.dragOverIdx
                                    dragging = false
                                    folderOverlayRoot.draggingOutside = false
                                    folderOverlayRoot.dragFromIdx = -1
                                    folderOverlayRoot.dragOverIdx = -1
                                    if (wasOutside) {
                                        folderOverlayRoot.removeAppRequested(folderOverlayRoot.folderId, fItem.modelData.favoriteId)
                                    } else if (fromI >= 0 && toI >= 0 && fromI !== toI) {
                                        folderOverlayRoot.reorderAppRequested(folderOverlayRoot.folderId, fromI, toI)
                                    }
                                }
                            }

                            onCanceled: {
                                dragging = false
                                folderOverlayRoot.draggingOutside = false
                                folderOverlayRoot.dragFromIdx = -1
                                folderOverlayRoot.dragOverIdx = -1
                            }

                            onClicked: (mouse) => {
                                if (dragging) return
                                if (mouse.button === Qt.LeftButton) {
                                    folderOverlayRoot.launchAppRequested(fItem.modelData.sourceRow, fItem.modelData.favoriteId)
                                } else if (mouse.button === Qt.RightButton) {
                                    fullRoot.showGlassMenu(fItem, [
                                        {
                                            text: i18n("Aç"),
                                            icon: "system-run",
                                            callback: function () {
                                                folderOverlayRoot.launchAppRequested(fItem.modelData.sourceRow, fItem.modelData.favoriteId)
                                            }
                                        },
                                        {
                                            text: i18n("Klasörden Çıkar"),
                                            icon: "list-remove",
                                            callback: function () {
                                                folderOverlayRoot.removeAppRequested(folderOverlayRoot.folderId, fItem.modelData.favoriteId)
                                            }
                                        }
                                    ], false)
                                }
                            }
                        }

                        // Hızlı çıkar (×) düğmesi
                        Rectangle {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 2
                            width: 18
                            height: 18
                            radius: 9
                            antialiasing: true
                            visible: fMouse.containsMouse || rmMouse.containsMouse
                            color: rmMouse.containsMouse ? Qt.rgba(0.90, 0.25, 0.25, 0.85) : fullRoot.pillBg

                            Kirigami.Icon {
                                anchors.centerIn: parent
                                source: "window-close"
                                implicitWidth: 10
                                implicitHeight: 10
                                color: rmMouse.containsMouse ? "#FFFFFF" : fullRoot.secondaryText
                            }

                            MouseArea {
                                id: rmMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: folderOverlayRoot.removeAppRequested(folderOverlayRoot.folderId, fItem.modelData.favoriteId)
                            }
                        }
                    }
                }
            }
        }
    }
}
