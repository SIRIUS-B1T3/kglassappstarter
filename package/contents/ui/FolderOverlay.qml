import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

// Küçük klasör simgesinden büyük klasör kartına kenarları büyüyerek açılan (morph) ve
// ana ekrandaki gibi akıcı sürükleme önizlemeli (dragGhost) buzlu cam klasör katmanı
Item {
    id: folderOverlayRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    property string folderId: ""
    property string folderName: ""
    property string folderColor: ""
    property var folderApps: [] // [{ favoriteId, title, icon, sourceRow }]
    property bool expanded: false
    property bool draggingOutside: false
    property int dragFromIdx: -1
    property int dragOverIdx: -1
    property string dragGhostTitle: ""
    property var dragGhostIcon: ""
    property real dragGhostX: 0
    property real dragGhostY: 0

    // Küçük klasör simgesinin başlangıç geometrisi (morph animasyonu için)
    property real originX: width / 2 - 22
    property real originY: height / 2 - 22
    property real originW: 44
    property real originH: 44

    readonly property bool isOpen: folderId.length > 0
    readonly property var accentPalette: ["", "#3B82F6", "#14B8A6", "#8B5CF6", "#F59E0B", "#EC4899"]

    readonly property real targetW: Math.min(Math.max(260, width - 44), 344)
    readonly property real targetH: Math.min(Math.max(220, height - 80), Math.max(236, 108 + Math.ceil(Math.max(1, folderApps.length) / 3) * 86))
    readonly property real targetX: Math.round((width - targetW) / 2)
    readonly property real targetY: Math.round((height - targetH) / 2)

    signal renameRequested(string folderId, string newName)
    signal colorChangeRequested(string folderId, string colorHex)
    signal removeAppRequested(string folderId, string favoriteId)
    signal ungroupRequested(string folderId)
    signal reorderAppRequested(string folderId, int fromIndex, int toIndex)
    signal launchAppRequested(int sourceRow, string favoriteId)
    signal closeRequested()

    anchors.fill: parent
    visible: isOpen || backdrop.opacity > 0.01
    enabled: expanded
    z: 40

    function syncApps(apps) {
        folderApps = apps || []
        folderListModel.clear()
        for (let i = 0; i < folderApps.length; i++) {
            const a = folderApps[i]
            folderListModel.append({
                favoriteId: a.favoriteId || "",
                title: a.title || "",
                sourceRow: a.sourceRow !== undefined ? a.sourceRow : -1
            })
        }
    }

    function iconForRow(idx) {
        if (idx >= 0 && idx < folderApps.length && folderApps[idx].icon) {
            return folderApps[idx].icon
        }
        return "application-x-executable"
    }

    function openFolder(id, name, apps, colorHex, autoFocusName, anchorItem) {
        closeCleanupTimer.stop()
        if (anchorItem) {
            const aGlob = anchorItem.mapToGlobal(0, 0)
            const rGlob = folderOverlayRoot.mapToGlobal(0, 0)
            originX = Math.round(aGlob.x - rGlob.x)
            originY = Math.round(aGlob.y - rGlob.y)
            originW = Math.max(36, Math.round(anchorItem.width))
            originH = Math.max(36, Math.round(anchorItem.height))
        } else {
            originW = 48
            originH = 48
            originX = Math.round((width - originW) / 2)
            originY = Math.round((height - originH) / 2)
        }

        // Morph başlangıcını küçük klasör konumuna anında oturt
        morphEnabled = false
        expanded = false
        folderId = id || ""
        folderName = name || i18n("Yeni Klasör")
        folderColor = colorHex || ""
        draggingOutside = false
        dragFromIdx = -1
        dragOverIdx = -1
        syncApps(apps)
        nameField.text = folderName

        Qt.callLater(function () {
            folderOverlayRoot.morphEnabled = true
            folderOverlayRoot.expanded = true
            if (autoFocusName) {
                nameField.forceActiveFocus()
                nameField.selectAll()
            }
        })
    }

    function closeFolder() {
        if (!isOpen && !expanded) return
        if (folderId.length > 0 && nameField.text.trim().length > 0 && nameField.text.trim() !== folderName) {
            renameRequested(folderId, nameField.text.trim())
        }
        draggingOutside = false
        dragFromIdx = -1
        dragOverIdx = -1
        morphEnabled = true
        expanded = false
        closeCleanupTimer.restart()
    }

    property bool morphEnabled: false

    Timer {
        id: closeCleanupTimer
        interval: Math.max(20, fullRoot.animView + 10)
        repeat: false
        onTriggered: {
            if (!folderOverlayRoot.expanded) {
                folderOverlayRoot.folderId = ""
                folderOverlayRoot.folderColor = ""
                folderOverlayRoot.folderApps = []
                folderListModel.clear()
                folderOverlayRoot.closeRequested()
            }
        }
    }

    ListModel {
        id: folderListModel
    }

    // Arka plan yumuşak karartma
    Rectangle {
        id: backdrop
        anchors.fill: parent
        radius: fullRoot.cardRadius
        color: Qt.rgba(0, 0, 0, fullRoot.isDarkGlass ? 0.40 : 0.18)
        opacity: folderOverlayRoot.expanded ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: folderOverlayRoot.closeFolder()
        }
    }

    // Küçük klasör kutusundan büyük klasör kartına kenarları büyüyerek açılan cam kart
    Rectangle {
        id: folderCard
        x: folderOverlayRoot.expanded ? folderOverlayRoot.targetX : folderOverlayRoot.originX
        y: folderOverlayRoot.expanded ? folderOverlayRoot.targetY : folderOverlayRoot.originY
        width: folderOverlayRoot.expanded ? folderOverlayRoot.targetW : folderOverlayRoot.originW
        height: folderOverlayRoot.expanded ? folderOverlayRoot.targetH : folderOverlayRoot.originH
        radius: folderOverlayRoot.expanded ? 18 : 12
        antialiasing: true
        clip: true
        opacity: folderOverlayRoot.expanded ? 1.0 : 0.0

        color: fullRoot.isDarkGlass
               ? Qt.rgba(0.13, 0.15, 0.20, 0.96)
               : Qt.rgba(0.96, 0.97, 0.99, 0.97)
        border.width: folderOverlayRoot.draggingOutside ? 2 : 1
        border.color: folderOverlayRoot.draggingOutside
                      ? Qt.rgba(0.92, 0.28, 0.28, 0.85)
                      : (folderOverlayRoot.folderColor.length > 0
                         ? Qt.alpha(Qt.color(folderOverlayRoot.folderColor), 0.55)
                         : fullRoot.outerBorderColor)

        Behavior on x { enabled: folderOverlayRoot.morphEnabled; NumberAnimation { duration: fullRoot.animView; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: folderOverlayRoot.morphEnabled; NumberAnimation { duration: fullRoot.animView; easing.type: Easing.OutCubic } }
        Behavior on width { enabled: folderOverlayRoot.morphEnabled; NumberAnimation { duration: fullRoot.animView; easing.type: Easing.OutCubic } }
        Behavior on height { enabled: folderOverlayRoot.morphEnabled; NumberAnimation { duration: fullRoot.animView; easing.type: Easing.OutCubic } }
        Behavior on radius { enabled: folderOverlayRoot.morphEnabled; NumberAnimation { duration: fullRoot.animView; easing.type: Easing.OutCubic } }
        Behavior on opacity { enabled: folderOverlayRoot.morphEnabled; NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation { duration: fullRoot.animFast } }

        // İç cam parlaklığı
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, parent.radius - 1)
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
            opacity: folderOverlayRoot.expanded ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }

            // Düzenlenebilir klasör adı + dağıt + kapat düğmeleri
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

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
                    Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }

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
                          : i18n("Sıralayın veya dışarı sürükleyin")
                    font.pixelSize: 10
                    color: folderOverlayRoot.draggingOutside ? "#EF4444" : fullRoot.secondaryText
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: fullRoot.dividerColor
            }

            // Klasör içi uygulamalar ızgarası (ana ekrandaki gibi akıcı sürükleme ve yer değiştirme)
            GridView {
                id: folderGrid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                interactive: folderOverlayRoot.dragFromIdx < 0
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: Math.floor(width / 3)
                cellHeight: 84

                model: folderListModel

                displaced: Transition {
                    NumberAnimation { properties: "x,y"; duration: fullRoot.animView; easing.type: Easing.OutCubic }
                }
                move: Transition {
                    NumberAnimation { properties: "x,y"; duration: fullRoot.animView; easing.type: Easing.OutCubic }
                }

                QQC2.ScrollBar.vertical: GlassScrollBar {
                    fullRoot: folderOverlayRoot.fullRoot
                }

                delegate: Item {
                    id: fItem
                    width: folderGrid.cellWidth
                    height: folderGrid.cellHeight

                    required property int index
                    required property string favoriteId
                    required property string title
                    required property int sourceRow

                    readonly property var appIcon: folderOverlayRoot.iconForRow(index)
                    readonly property bool isBeingDragged: folderOverlayRoot.dragFromIdx === index
                    readonly property bool isReorderTarget: !folderOverlayRoot.draggingOutside
                        && folderOverlayRoot.dragFromIdx >= 0
                        && folderOverlayRoot.dragOverIdx === index
                        && folderOverlayRoot.dragFromIdx !== index

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: fItem.isReorderTarget ? 15 : 12
                        antialiasing: true
                        opacity: fItem.isBeingDragged ? 0.28 : 1.0
                        color: fItem.isReorderTarget
                               ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.30 : 0.18)
                               : (fMouse.containsMouse ? fullRoot.itemHoverBg : "transparent")
                        border.width: fItem.isReorderTarget ? 2 : 0
                        border.color: fullRoot.accentColor
                        scale: fItem.isReorderTarget
                               ? 1.07
                               : (fItem.isBeingDragged ? 0.90 : (fMouse.pressed ? 0.95 : (fMouse.containsMouse ? 1.03 : 1.0)))

                        Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
                        Behavior on radius { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: fullRoot.animFast } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 4

                            Kirigami.Icon {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 38
                                implicitHeight: 38
                                source: fItem.appIcon
                                scale: fMouse.pressed ? 0.94 : (fMouse.containsMouse ? 1.06 : 1.0)
                                Behavior on scale { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
                            }

                            QQC2.Label {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: fItem.title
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
                            preventStealing: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: folderOverlayRoot.dragFromIdx >= 0 ? Qt.ClosedHandCursor : Qt.PointingHandCursor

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
                                if (!dragging && (Math.abs(mouse.x - pressX) > 8 || Math.abs(mouse.y - pressY) > 8)) {
                                    dragging = true
                                    folderOverlayRoot.dragFromIdx = fItem.index
                                    folderOverlayRoot.dragOverIdx = fItem.index
                                    folderOverlayRoot.dragGhostTitle = fItem.title
                                    folderOverlayRoot.dragGhostIcon = fItem.appIcon
                                }
                                if (dragging) {
                                    // İmleci takip eden hayalet simge konumu
                                    const ghostPt = fMouse.mapToItem(folderOverlayRoot, mouse.x, mouse.y)
                                    folderOverlayRoot.dragGhostX = ghostPt.x - 40
                                    folderOverlayRoot.dragGhostY = ghostPt.y - 40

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
                                        folderOverlayRoot.removeAppRequested(folderOverlayRoot.folderId, fItem.favoriteId)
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
                                    folderOverlayRoot.launchAppRequested(fItem.sourceRow, fItem.favoriteId)
                                } else if (mouse.button === Qt.RightButton) {
                                    fullRoot.showGlassMenu(fItem, [
                                        {
                                            text: i18n("Aç"),
                                            icon: "system-run",
                                            callback: function () {
                                                folderOverlayRoot.launchAppRequested(fItem.sourceRow, fItem.favoriteId)
                                            }
                                        },
                                        {
                                            text: i18n("Klasörden Çıkar"),
                                            icon: "list-remove",
                                            callback: function () {
                                                folderOverlayRoot.removeAppRequested(folderOverlayRoot.folderId, fItem.favoriteId)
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
                            opacity: (fMouse.containsMouse || rmMouse.containsMouse) && !fItem.isBeingDragged ? 1.0 : 0.0
                            scale: (fMouse.containsMouse || rmMouse.containsMouse) && !fItem.isBeingDragged ? 1.0 : 0.75
                            visible: opacity > 0.01
                            color: rmMouse.containsMouse ? Qt.rgba(0.90, 0.25, 0.25, 0.85) : fullRoot.pillBg

                            Behavior on opacity { NumberAnimation { duration: fullRoot.animFast } }
                            Behavior on scale { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }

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
                                onClicked: folderOverlayRoot.removeAppRequested(folderOverlayRoot.folderId, fItem.favoriteId)
                            }
                        }
                    }
                }
            }
        }
    }

    // Klasör içi sürüklemede imleci takip eden buzlu cam hayalet simge (z: 80)
    Rectangle {
        id: folderDragGhost
        z: 80
        x: folderOverlayRoot.dragGhostX
        y: folderOverlayRoot.dragGhostY
        width: 80
        height: 80
        radius: 15
        antialiasing: true
        visible: opacity > 0.01
        opacity: folderOverlayRoot.dragFromIdx >= 0 ? 0.94 : 0.0
        scale: folderOverlayRoot.dragFromIdx >= 0 ? 1.10 : 0.85
        color: fullRoot.isDarkGlass
               ? Qt.rgba(0.16, 0.19, 0.25, 0.94)
               : Qt.rgba(0.98, 0.99, 1.0, 0.95)
        border.width: folderOverlayRoot.draggingOutside ? 2 : 1
        border.color: folderOverlayRoot.draggingOutside ? "#EF4444" : fullRoot.accentColor

        Behavior on opacity { NumberAnimation { duration: fullRoot.animFast } }
        Behavior on scale { NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic } }
        Behavior on border.color { ColorAnimation { duration: fullRoot.animMicro } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 4

            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 38
                implicitHeight: 38
                source: folderOverlayRoot.dragGhostIcon || "application-x-executable"
            }

            QQC2.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: folderOverlayRoot.dragGhostTitle
                font.pixelSize: 11
                font.weight: Font.Medium
                color: fullRoot.primaryText
                elide: Text.ElideRight
            }
        }
    }
}
