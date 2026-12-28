import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQml
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

// Duyarlı 2B "Uygulamalar" ızgarası: tüm satır ve sütunlar arası akıcı animasyonlu sürükle-bırak klasörleme
Item {
    id: gridRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    signal openFolderRequested(string folderId, string folderName, var folderApps, string folderColor, bool autoFocusName, var anchorItem)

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

    property var folders: []
    property int dragFromGridIndex: -1
    property int dragTargetGridIndex: -1
    property string dragDropMode: "" // "group" | "reorder"
    property string dragGhostTitle: ""
    property var dragGhostIcon: ""
    property real dragGhostX: 0
    property real dragGhostY: 0

    readonly property int densityMode: Plasmoid.configuration.gridDensity
    readonly property int cellMinWidth: densityMode === 0 ? 90 : (densityMode === 2 ? 122 : 104)
    readonly property int tileIconSize: densityMode === 0 ? 34 : (densityMode === 2 ? 50 : 42)
    readonly property int gridColumns: Math.max(3, Math.floor(width / cellMinWidth))
    readonly property int baseRowHeight: densityMode === 0 ? 76 : (densityMode === 2 ? 98 : 86)
    readonly property int rowHeight: Plasmoid.configuration.showAppSubtitles ? (baseRowHeight + 10) : baseRowHeight
    readonly property int rowCount: Math.max(1, Math.ceil(displayModel.count / gridColumns))
    implicitHeight: Math.min(280, rowCount * rowHeight)

    function parseFolders() {
        try {
            const raw = Plasmoid.configuration.appFolders || "[]"
            const arr = JSON.parse(raw)
            return Array.isArray(arr) ? arr : []
        } catch (e) {
            return []
        }
    }

    function saveFolders(list) {
        folders = list
        Plasmoid.configuration.appFolders = JSON.stringify(list)
        rebuildDisplayItems()
    }

    function findCacheByFavId(favId) {
        if (!favId) return null
        for (let i = 0; i < sourceCache.count; i++) {
            const obj = sourceCache.objectAt(i)
            if (obj && obj.favoriteId === favId) return obj
        }
        return null
    }

    function getFolderApps(folderId) {
        const res = []
        for (let i = 0; i < folders.length; i++) {
            if (folders[i].id === folderId) {
                const ids = folders[i].apps || []
                for (let j = 0; j < ids.length; j++) {
                    const entry = findCacheByFavId(ids[j])
                    if (entry) {
                        res.push({
                            favoriteId: entry.favoriteId,
                            title: entry.title,
                            icon: entry.icon,
                            sourceRow: entry.sourceRow
                        })
                    }
                }
                break
            }
        }
        return res
    }

    function createFolder(favIdA, favIdB) {
        if (!favIdA || !favIdB || favIdA === favIdB) return
        const next = folders.slice()
        next.push({
            id: "folder_" + Date.now(),
            name: i18n("Yeni Klasör"),
            color: "",
            apps: [favIdA, favIdB]
        })
        saveFolders(next)
    }

    function addAppToFolder(folderId, favId) {
        if (!folderId || !favId) return
        const next = folders.map(function (f) {
            if (f.id === folderId) {
                const apps = (f.apps || []).slice()
                if (apps.indexOf(favId) === -1) apps.push(favId)
                return { id: f.id, name: f.name, color: f.color || "", apps: apps }
            }
            return f
        })
        saveFolders(next)
    }

    function removeAppFromFolder(folderId, favId) {
        const next = []
        for (let i = 0; i < folders.length; i++) {
            const f = folders[i]
            if (f.id === folderId) {
                const remaining = (f.apps || []).filter(function (id) { return id !== favId })
                if (remaining.length >= 2) {
                    next.push({ id: f.id, name: f.name, color: f.color || "", apps: remaining })
                }
            } else {
                next.push(f)
            }
        }
        saveFolders(next)
    }

    function renameFolder(folderId, newName) {
        const clean = String(newName || "").trim()
        if (clean.length === 0) return
        const next = folders.map(function (f) {
            if (f.id === folderId) {
                return { id: f.id, name: clean, color: f.color || "", apps: f.apps }
            }
            return f
        })
        saveFolders(next)
    }

    function setFolderColor(folderId, colorHex) {
        const next = folders.map(function (f) {
            if (f.id === folderId) {
                return { id: f.id, name: f.name, color: colorHex || "", apps: f.apps }
            }
            return f
        })
        saveFolders(next)
    }

    function reorderFolderApp(folderId, fromIdx, toIdx) {
        if (fromIdx === toIdx || fromIdx < 0 || toIdx < 0) return
        const next = folders.map(function (f) {
            if (f.id === folderId && Array.isArray(f.apps) && fromIdx < f.apps.length && toIdx < f.apps.length) {
                const copy = f.apps.slice()
                const moved = copy.splice(fromIdx, 1)[0]
                copy.splice(toIdx, 0, moved)
                return { id: f.id, name: f.name, color: f.color || "", apps: copy }
            }
            return f
        })
        saveFolders(next)
    }

    function ungroupFolder(folderId) {
        const next = folders.filter(function (f) { return f.id !== folderId })
        saveFolders(next)
    }

    function launchByRowOrFavId(sourceRow, favId) {
        if (!activeModel) return
        if (sourceRow >= 0 && sourceRow < activeModel.count) {
            activeModel.trigger(sourceRow, "", null)
            plasmoidRoot.closeLauncher()
            return
        }
        const entry = findCacheByFavId(favId)
        if (entry && entry.sourceRow >= 0) {
            activeModel.trigger(entry.sourceRow, "", null)
            plasmoidRoot.closeLauncher()
        }
    }

    function launchQuickSlot(slotIndex) {
        if (slotIndex < 0 || slotIndex >= displayModel.count) return
        const item = displayModel.get(slotIndex)
        if (!item) return
        if (item.itemType === "folder") {
            const tile = appGrid.itemAtIndex(slotIndex)
            openFolderRequested(item.folderId, item.title, getFolderApps(item.folderId), item.folderColor || "", false, tile)
        } else {
            launchByRowOrFavId(item.sourceRow, item.favoriteId)
        }
    }

    function rebuildDisplayItems() {
        displayModel.clear()
        const groupedIds = {}
        const validFolders = []

        for (let i = 0; i < folders.length; i++) {
            const f = folders[i]
            if (!f || !Array.isArray(f.apps)) continue
            const presentApps = []
            for (let j = 0; j < f.apps.length; j++) {
                if (findCacheByFavId(f.apps[j])) {
                    presentApps.push(f.apps[j])
                }
            }
            if (presentApps.length >= 2) {
                validFolders.push({ id: f.id, name: f.name || i18n("Klasör"), color: f.color || "", apps: presentApps })
                for (let k = 0; k < presentApps.length; k++) {
                    groupedIds[presentApps[k]] = true
                }
            }
        }

        for (let i = 0; i < validFolders.length; i++) {
            const vf = validFolders[i]
            displayModel.append({
                itemType: "folder",
                folderId: vf.id,
                folderColor: vf.color,
                title: vf.name,
                subtitle: i18n("%1 uygulama", vf.apps.length),
                favoriteId: "",
                sourceRow: -1
            })
        }

        const total = Math.min(sourceCache.count, maxVisibleItems + Object.keys(groupedIds).length)
        for (let i = 0; i < total && displayModel.count < maxVisibleItems; i++) {
            const entry = sourceCache.objectAt(i)
            if (!entry) continue
            if (entry.favoriteId && groupedIds[entry.favoriteId]) continue
            displayModel.append({
                itemType: "app",
                folderId: "",
                folderColor: "",
                title: entry.title,
                subtitle: entry.subtitle,
                favoriteId: entry.favoriteId,
                sourceRow: entry.sourceRow
            })
        }
    }

    onActiveModelChanged: rebuildTimer.restart()

    Component.onCompleted: {
        folders = parseFolders()
        rebuildTimer.restart()
    }

    Connections {
        target: Plasmoid.configuration
        function onAppFoldersChanged() {
            gridRoot.folders = gridRoot.parseFolders()
            rebuildTimer.restart()
        }
    }

    Timer {
        id: rebuildTimer
        interval: 25
        repeat: false
        onTriggered: gridRoot.rebuildDisplayItems()
    }

    Instantiator {
        id: sourceCache
        model: gridRoot.activeModel
        delegate: QtObject {
            required property int index
            required property var model
            readonly property int sourceRow: index
            readonly property string title: model.display || ""
            readonly property string subtitle: model.description || ""
            readonly property string favoriteId: model.favoriteId || ""
            readonly property var icon: model.decoration
            readonly property var actionList: model.actionList
        }
        onObjectAdded: rebuildTimer.restart()
        onObjectRemoved: rebuildTimer.restart()
    }

    ListModel {
        id: displayModel
    }

    function focusGrid() {
        if (appGrid.count > 0) {
            if (appGrid.currentIndex < 0) appGrid.currentIndex = 0
            appGrid.forceActiveFocus()
        }
    }

    function openAppContextMenu(anchorItem, sourceRow, favId) {
        const entry = (sourceRow >= 0 && sourceRow < sourceCache.count) ? sourceCache.objectAt(sourceRow) : findCacheByFavId(favId)
        const items = [
            {
                text: i18n("Aç"),
                icon: "system-run",
                callback: function () { gridRoot.launchByRowOrFavId(sourceRow, favId) }
            }
        ]

        if (favId && favId.length > 0) {
            const pinned = plasmoidRoot.favoritesModel.isFavorite(favId)
            items.push({
                text: pinned ? i18n("Uygulamalardan Kaldır") : i18n("Uygulamalara Sabitle"),
                icon: pinned ? "window-unpin" : "pin",
                callback: function () {
                    if (pinned) plasmoidRoot.favoritesModel.removeFavorite(favId)
                    else plasmoidRoot.favoritesModel.addFavorite(favId, -1)
                }
            })
        }

        if (gridRoot.isFavoritesSource && sourceRow >= 0 && plasmoidRoot.favoritesModel.count > 1) {
            items.push({ separator: true })
            if (sourceRow > 0) {
                items.push({
                    text: i18n("Sola Taşı"),
                    icon: "arrow-left",
                    callback: function () { plasmoidRoot.favoritesModel.moveRow(sourceRow, sourceRow - 1) }
                })
            }
            if (sourceRow + 1 < plasmoidRoot.favoritesModel.count) {
                items.push({
                    text: i18n("Sağa Taşı"),
                    icon: "arrow-right",
                    callback: function () { plasmoidRoot.favoritesModel.moveRow(sourceRow, sourceRow + 1) }
                })
            }
        }

        const nativeActions = entry ? entry.actionList : null
        if (nativeActions && nativeActions.length > 0) {
            items.push({ separator: true })
            for (let i = 0; i < nativeActions.length; i++) {
                const act = nativeActions[i]
                if (!act) continue
                if (act.type === "separator") { items.push({ separator: true }); continue }
                if (act.actionId === "_kicker_favorite_remove" || act.actionId === "_kicker_favorite_add") continue
                const aId = act.actionId || ""
                const aArg = act.actionArgument
                items.push({
                    text: act.text || "",
                    icon: act.icon || "",
                    callback: function () {
                        gridRoot.activeModel.trigger(sourceRow, aId, aArg)
                        plasmoidRoot.closeLauncher()
                    }
                })
            }
        }

        fullRoot.showGlassMenu(anchorItem, items, false)
    }

    function openFolderContextMenu(anchorItem, folderId, folderName, folderColor) {
        fullRoot.showGlassMenu(anchorItem, [
            {
                text: i18n("Klasörü Aç"),
                icon: "folder-open",
                callback: function () {
                    gridRoot.openFolderRequested(folderId, folderName, gridRoot.getFolderApps(folderId), folderColor || "", false, anchorItem)
                }
            },
            {
                text: i18n("Yeniden Adlandır"),
                icon: "edit-rename",
                callback: function () {
                    gridRoot.openFolderRequested(folderId, folderName, gridRoot.getFolderApps(folderId), folderColor || "", true, anchorItem)
                }
            },
            { separator: true },
            {
                text: i18n("Klasörü Dağıt"),
                icon: "edit-delete",
                callback: function () {
                    gridRoot.ungroupFolder(folderId)
                    fullRoot.showToast(i18n("Klasör dağıtıldı"), "folder-open")
                }
            }
        ], false)
    }

    GridView {
        id: appGrid
        anchors.fill: parent
        clip: true
        // Ana ekranda kaydırma kapalı -> hem tertemiz sabit görünüm hem kesintisiz 2B sürükle-bırak
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: -1

        readonly property int columns: gridRoot.gridColumns
        cellWidth: Math.floor(width / columns)
        cellHeight: gridRoot.rowHeight

        model: displayModel

        displaced: Transition {
            NumberAnimation { properties: "x,y"; duration: fullRoot.animView; easing.type: Easing.OutCubic }
        }
        move: Transition {
            NumberAnimation { properties: "x,y"; duration: fullRoot.animView; easing.type: Easing.OutCubic }
        }

        Keys.onReturnPressed: (event) => {
            if (currentIndex >= 0 && currentIndex < count && currentItem) {
                currentItem.triggerActivate()
                event.accepted = true
            }
        }
        Keys.onEnterPressed: (event) => {
            if (currentIndex >= 0 && currentIndex < count && currentItem) {
                currentItem.triggerActivate()
                event.accepted = true
            }
        }
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Home && count > 0) {
                currentIndex = 0
                event.accepted = true
            } else if (event.key === Qt.Key_End && count > 0) {
                currentIndex = count - 1
                event.accepted = true
            } else if ((event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier)))
                    && currentItem && currentIndex >= 0) {
                currentItem.triggerContextMenu()
                event.accepted = true
            }
        }

        delegate: Item {
            id: tileWrapper
            width: appGrid.cellWidth
            height: appGrid.cellHeight

            required property int index
            required property string itemType
            required property string folderId
            required property string folderColor
            required property string title
            required property string subtitle
            required property string favoriteId
            required property int sourceRow

            readonly property bool isFolder: itemType === "folder"
            readonly property var appIconSource: {
                if (isFolder) return ""
                const entry = (sourceRow >= 0 && sourceRow < sourceCache.count) ? sourceCache.objectAt(sourceRow) : findCacheByFavId(favoriteId)
                return (entry && entry.icon) ? entry.icon : "application-x-executable"
            }
            readonly property var folderPreviewApps: isFolder ? gridRoot.getFolderApps(folderId) : []

            readonly property bool isCurrent: appGrid.activeFocus && appGrid.currentIndex === index
            readonly property bool isBeingDragged: gridRoot.dragFromGridIndex === index
            readonly property bool isDropTarget: gridRoot.dragFromGridIndex >= 0 && gridRoot.dragTargetGridIndex === index && gridRoot.dragFromGridIndex !== index
            readonly property bool isMergeTarget: isDropTarget && (isFolder || gridRoot.dragDropMode === "group")

            function triggerActivate() {
                if (isFolder) {
                    gridRoot.openFolderRequested(folderId, title, gridRoot.getFolderApps(folderId), folderColor, false, folderBadge)
                } else {
                    gridRoot.launchByRowOrFavId(sourceRow, favoriteId)
                }
            }

            function triggerContextMenu() {
                if (isFolder) {
                    gridRoot.openFolderContextMenu(folderBadge, folderId, title, folderColor)
                } else {
                    gridRoot.openAppContextMenu(tileBg, sourceRow, favoriteId)
                }
            }

            Rectangle {
                id: tileBg
                anchors.fill: parent
                anchors.margins: 4
                radius: tileWrapper.isMergeTarget ? 18 : 14
                antialiasing: true

                Accessible.role: Accessible.Button
                Accessible.name: tileWrapper.title
                Accessible.description: tileWrapper.subtitle

                color: tileWrapper.isMergeTarget
                       ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.34 : 0.22)
                       : (tileWrapper.isDropTarget
                          ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.18 : 0.12)
                          : (tileMouse.pressed
                             ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.18)
                             : (tileWrapper.isCurrent
                                ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.22 : 0.14)
                                : (tileMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"))))
                border.width: tileWrapper.isMergeTarget ? 2 : (tileWrapper.isDropTarget ? 1 : 0)
                border.color: fullRoot.accentColor
                opacity: tileWrapper.isBeingDragged ? 0.28 : 1.0
                scale: tileWrapper.isMergeTarget
                       ? 1.09
                       : (tileWrapper.isBeingDragged ? 0.90 : (tileMouse.pressed ? 0.95 : (tileMouse.containsMouse ? 1.03 : 1.0)))

                Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
                Behavior on radius { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: fullRoot.animFast } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4

                    Kirigami.Icon {
                        visible: !tileWrapper.isFolder
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: gridRoot.tileIconSize
                        implicitHeight: gridRoot.tileIconSize
                        source: tileWrapper.appIconSource
                        scale: tileMouse.pressed ? 0.94 : (tileMouse.containsMouse ? 1.06 : 1.0)
                        Behavior on scale { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
                    }

                    Rectangle {
                        id: folderBadge
                        visible: tileWrapper.isFolder
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 44
                        implicitHeight: 44
                        radius: 12
                        antialiasing: true
                        color: tileWrapper.folderColor.length > 0
                               ? Qt.alpha(Qt.color(tileWrapper.folderColor), fullRoot.isDarkGlass ? 0.28 : 0.18)
                               : fullRoot.pillBg
                        border.width: 1
                        border.color: tileWrapper.folderColor.length > 0
                                      ? Qt.alpha(Qt.color(tileWrapper.folderColor), 0.55)
                                      : fullRoot.pillBorder

                        GridLayout {
                            anchors.fill: parent
                            anchors.margins: 5
                            columns: 2
                            rowSpacing: 2
                            columnSpacing: 2

                            Repeater {
                                model: Math.min(4, tileWrapper.folderPreviewApps.length)
                                delegate: Kirigami.Icon {
                                    required property int index
                                    implicitWidth: 15
                                    implicitHeight: 15
                                    source: tileWrapper.folderPreviewApps[index].icon || "application-x-executable"
                                }
                            }
                        }
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: tileWrapper.title
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: fullRoot.primaryText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignHCenter
                        horizontalAlignment: Text.AlignHCenter
                        visible: Plasmoid.configuration.showAppSubtitles && text.length > 0
                        text: tileWrapper.subtitle
                        font.pixelSize: 10
                        color: fullRoot.secondaryText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }

                MouseArea {
                    id: tileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    preventStealing: !tileWrapper.isFolder
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: gridRoot.dragFromGridIndex >= 0 ? Qt.ClosedHandCursor : Qt.PointingHandCursor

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
                        if (tileWrapper.isFolder || !(mouse.buttons & Qt.LeftButton)) return
                        if (!dragging && (Math.abs(mouse.x - pressX) > 8 || Math.abs(mouse.y - pressY) > 8)) {
                            dragging = true
                            gridRoot.dragFromGridIndex = tileWrapper.index
                            gridRoot.dragTargetGridIndex = tileWrapper.index
                            gridRoot.dragGhostTitle = tileWrapper.title
                            gridRoot.dragGhostIcon = tileWrapper.appIconSource
                        }
                        if (dragging) {
                            // Ortak gridRoot kapsayıcısında 2B (X ve Y) hayalet simge konumu
                            const ghostPt = tileMouse.mapToItem(gridRoot, mouse.x, mouse.y)
                            gridRoot.dragGhostX = ghostPt.x - 42
                            gridRoot.dragGhostY = ghostPt.y - 42

                            // Tüm satır ve sütunlar boyunca 2B hedef tespiti
                            const gridPt = tileMouse.mapToItem(appGrid, mouse.x, mouse.y)
                            const targetIdx = appGrid.indexAt(gridPt.x + appGrid.contentX, gridPt.y + appGrid.contentY)
                            if (targetIdx >= 0 && targetIdx < displayModel.count) {
                                gridRoot.dragTargetGridIndex = targetIdx
                                const targetItem = appGrid.itemAtIndex(targetIdx)
                                if (targetItem) {
                                    const localPt = tileMouse.mapToItem(targetItem, mouse.x, mouse.y)
                                    const dx = Math.abs(localPt.x - targetItem.width / 2)
                                    const dy = Math.abs(localPt.y - targetItem.height / 2)
                                    gridRoot.dragDropMode = (dx < targetItem.width * 0.36 && dy < targetItem.height * 0.36)
                                                            ? "group" : "reorder"
                                }
                            } else {
                                gridRoot.dragTargetGridIndex = -1
                                gridRoot.dragDropMode = ""
                            }
                        }
                    }

                    onReleased: {
                        if (dragging) {
                            const fromIdx = gridRoot.dragFromGridIndex
                            const toIdx = gridRoot.dragTargetGridIndex
                            const mode = gridRoot.dragDropMode
                            dragging = false
                            gridRoot.dragFromGridIndex = -1
                            gridRoot.dragTargetGridIndex = -1
                            gridRoot.dragDropMode = ""

                            if (fromIdx >= 0 && toIdx >= 0 && fromIdx !== toIdx) {
                                const srcItem = displayModel.get(fromIdx)
                                const dstItem = displayModel.get(toIdx)
                                if (srcItem && dstItem && srcItem.itemType === "app") {
                                    if (dstItem.itemType === "folder") {
                                        if (srcItem.favoriteId) {
                                            gridRoot.addAppToFolder(dstItem.folderId, srcItem.favoriteId)
                                        }
                                    } else if (mode === "group" && srcItem.favoriteId && dstItem.favoriteId) {
                                        gridRoot.createFolder(dstItem.favoriteId, srcItem.favoriteId)
                                    } else if (gridRoot.isFavoritesSource && srcItem.sourceRow >= 0 && dstItem.sourceRow >= 0) {
                                        plasmoidRoot.favoritesModel.moveRow(srcItem.sourceRow, dstItem.sourceRow)
                                    }
                                }
                            }
                        }
                    }

                    onCanceled: {
                        dragging = false
                        gridRoot.dragFromGridIndex = -1
                        gridRoot.dragTargetGridIndex = -1
                        gridRoot.dragDropMode = ""
                    }

                    onClicked: (mouse) => {
                        if (dragging) return
                        mouse.accepted = true
                        if (mouse.button === Qt.LeftButton) {
                            tileWrapper.triggerActivate()
                        } else if (mouse.button === Qt.RightButton) {
                            tileWrapper.triggerContextMenu()
                        }
                    }
                }
            }
        }
    }

    // İmleci akıcı takip eden buzlu cam sürükleme önizlemesi (tüm satırların üzerinde z: 60)
    Rectangle {
        id: dragGhost
        z: 60
        x: gridRoot.dragGhostX
        y: gridRoot.dragGhostY
        width: 84
        height: 84
        radius: 16
        antialiasing: true
        visible: opacity > 0.01
        opacity: gridRoot.dragFromGridIndex >= 0 ? 0.94 : 0.0
        scale: gridRoot.dragFromGridIndex >= 0 ? 1.10 : 0.85
        color: fullRoot.isDarkGlass
               ? Qt.rgba(0.16, 0.19, 0.25, 0.92)
               : Qt.rgba(0.98, 0.99, 1.0, 0.94)
        border.width: 1
        border.color: fullRoot.accentColor

        Behavior on opacity { NumberAnimation { duration: fullRoot.animFast } }
        Behavior on scale { NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 4

            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 42
                implicitHeight: 42
                source: gridRoot.dragGhostIcon || "application-x-executable"
            }

            QQC2.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: gridRoot.dragGhostTitle
                font.pixelSize: 11
                font.weight: Font.Medium
                color: fullRoot.primaryText
                elide: Text.ElideRight
            }
        }
    }
}
