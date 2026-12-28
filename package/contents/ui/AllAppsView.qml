import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQml
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

// "Tüm Uygulamalar" görünümü: kategoriler yerine doğrudan alfabetik kurulu uygulamalar listelenir
ColumnLayout {
    id: allAppsRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    signal backRequested()

    property bool isListView: Plasmoid.configuration.allAppsListView
    property string activeJumpLetter: ""

    readonly property var alphabetLetters: [
        "A", "B", "C", "Ç", "D", "E", "F", "G", "H", "I", "İ",
        "J", "K", "L", "M", "N", "O", "Ö", "P", "R", "S", "Ş",
        "T", "U", "Ü", "V", "W", "Y", "Z"
    ]

    function normalizeLetter(ch) {
        if (!ch) return ""
        return String(ch).charAt(0).replace(/İ/g, "İ").toLocaleUpperCase("tr-TR")
    }

    function jumpToLetter(letter) {
        activeJumpLetter = letter
        const target = normalizeLetter(letter)
        const count = appNamesCache.count
        for (let i = 0; i < count; i++) {
            const obj = appNamesCache.objectAt(i)
            if (!obj || !obj.title) continue
            const first = normalizeLetter(obj.title)
            if (first === target || first.localeCompare(target, "tr") >= 0) {
                if (isListView) {
                    appsList.positionViewAtIndex(i, ListView.Beginning)
                    appsList.currentIndex = i
                } else {
                    allAppsGrid.positionViewAtIndex(i, GridView.Beginning)
                    allAppsGrid.currentIndex = i
                }
                return
            }
        }
    }

    Instantiator {
        id: appNamesCache
        model: plasmoidRoot.allAppsModel
        delegate: QtObject {
            required property var model
            readonly property string title: model.display || ""
        }
    }

    spacing: 10

    function focusList() {
        if (isListView) {
            if (appsList.count > 0 && appsList.currentIndex < 0) appsList.currentIndex = 0
            appsList.forceActiveFocus()
        } else {
            if (allAppsGrid.count > 0 && allAppsGrid.currentIndex < 0) allAppsGrid.currentIndex = 0
            allAppsGrid.forceActiveFocus()
        }
    }

    function launchAppRow(rowIndex, modelData) {
        if (modelData && modelData.hasChildren === true) {
            return
        }
        const ok = plasmoidRoot.allAppsModel.trigger(rowIndex, "", null)
        if (ok !== false) {
            plasmoidRoot.closeLauncher()
        }
    }

    function openContextMenuFor(anchorItem, rowIndex, modelData) {
        const items = [
            {
                text: i18n("Aç"),
                icon: "system-run",
                callback: function () {
                    allAppsRoot.launchAppRow(rowIndex, modelData)
                }
            }
        ]

        const favId = modelData.favoriteId || ""
        if (favId.length > 0) {
            const pinned = plasmoidRoot.favoritesModel.isFavorite(favId)
            items.push({
                text: pinned ? i18n("Uygulamalardan Kaldır") : i18n("Uygulamalara Sabitle"),
                icon: pinned ? "window-unpin" : "pin",
                callback: function () {
                    if (pinned) {
                        plasmoidRoot.favoritesModel.removeFavorite(favId)
                    } else {
                        plasmoidRoot.favoritesModel.addFavorite(favId, -1)
                    }
                }
            })
        }

        // Yerel KDE .desktop eylemleri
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
                if (act.actionId === "_kicker_favorite_remove" || act.actionId === "_kicker_favorite_add") {
                    continue
                }
                const aId = act.actionId || ""
                const aArg = act.actionArgument
                items.push({
                    text: act.text || "",
                    icon: act.icon || "",
                    callback: function () {
                        plasmoidRoot.allAppsModel.trigger(rowIndex, aId, aArg)
                        plasmoidRoot.closeLauncher()
                    }
                })
            }
        }

        items.push({ separator: true })
        items.push({
            text: i18n("Uygulamaları Düzenle..."),
            icon: "kmenuedit",
            callback: function () {
                plasmoidRoot.processRunner.runMenuEditor()
                plasmoidRoot.closeLauncher()
            }
        })

        fullRoot.showGlassMenu(anchorItem, items, false)
    }

    // Header: Tüm Uygulamalar + Liste/Izgara geçişi + < Geri butonu
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 2
        spacing: 8

        QQC2.Label {
            text: i18n("Tüm Uygulamalar")
            font.pixelSize: 15
            font.weight: Font.DemiBold
            color: fullRoot.primaryText
            Layout.fillWidth: true
        }

        // Izgara / Liste görünüm geçiş düğmesi
        Rectangle {
            implicitWidth: 30
            implicitHeight: 30
            radius: 10
            antialiasing: true
            color: viewToggleMouse.containsMouse ? fullRoot.pillHoverBg : fullRoot.pillBg
            border.width: 1
            border.color: fullRoot.pillBorder

            Accessible.role: Accessible.Button
            Accessible.name: allAppsRoot.isListView ? i18n("Izgara Görünümüne Geç") : i18n("Liste Görünümüne Geç")

            Behavior on color { ColorAnimation { duration: 120 } }

            Kirigami.Icon {
                anchors.centerIn: parent
                source: allAppsRoot.isListView ? "view-grid" : "view-list-details"
                implicitWidth: 14
                implicitHeight: 14
                color: fullRoot.primaryText
            }

            MouseArea {
                id: viewToggleMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    allAppsRoot.isListView = !allAppsRoot.isListView
                    Plasmoid.configuration.allAppsListView = allAppsRoot.isListView
                }
            }

            QQC2.ToolTip.visible: viewToggleMouse.containsMouse
            QQC2.ToolTip.text: allAppsRoot.isListView ? i18n("Izgara Görünümü") : i18n("Liste Görünümü")
        }

        // < Geri butonu
        Rectangle {
            implicitWidth: backBtnRow.implicitWidth + 20
            implicitHeight: 30
            radius: 10
            antialiasing: true
            visible: Plasmoid.configuration.defaultView === 0
            color: backMouse.containsMouse ? fullRoot.pillHoverBg : fullRoot.pillBg
            border.width: 1
            border.color: fullRoot.pillBorder

            Accessible.role: Accessible.Button
            Accessible.name: i18n("Geri")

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

    // Uygulamalar + Sağda Alfabetik Hızlı Atlama Şeridi (A–Z)
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 4

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // 1. Duyarlı Izgara Görünümü (pencere genişliğine göre dinamik sütun sayısı)
            GridView {
                id: allAppsGrid
                anchors.fill: parent
                visible: !allAppsRoot.isListView
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                currentIndex: -1

                readonly property int columns: Math.max(3, Math.floor(width / 104))
                cellWidth: Math.floor(width / columns)
                cellHeight: Plasmoid.configuration.showAppSubtitles ? 96 : 86

                model: plasmoidRoot.allAppsModel

                QQC2.ScrollBar.vertical: GlassScrollBar {
                    fullRoot: allAppsRoot.fullRoot
                }

                Keys.onReturnPressed: (event) => {
                    if (currentIndex >= 0 && currentIndex < count && currentItem) {
                        currentItem.triggerLaunch()
                        event.accepted = true
                    }
                }
                Keys.onEnterPressed: (event) => {
                    if (currentIndex >= 0 && currentIndex < count && currentItem) {
                        currentItem.triggerLaunch()
                        event.accepted = true
                    }
                }
                Keys.onPressed: (event) => {
                    const pageStep = columns * 3
                    if (event.key === Qt.Key_Home && count > 0) {
                        currentIndex = 0
                        event.accepted = true
                    } else if (event.key === Qt.Key_End && count > 0) {
                        currentIndex = count - 1
                        event.accepted = true
                    } else if (event.key === Qt.Key_PageUp && count > 0) {
                        currentIndex = Math.max(0, currentIndex - pageStep)
                        event.accepted = true
                    } else if (event.key === Qt.Key_PageDown && count > 0) {
                        currentIndex = Math.min(count - 1, currentIndex + pageStep)
                        event.accepted = true
                    } else if ((event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier)))
                            && currentItem && currentIndex >= 0) {
                        currentItem.triggerContextMenu()
                        event.accepted = true
                    }
                }

                delegate: Item {
                    id: appTile
                    width: allAppsGrid.cellWidth
                    height: allAppsGrid.cellHeight

                    required property int index
                    required property var model

                    function triggerLaunch() {
                        allAppsRoot.launchAppRow(appTile.index, appTile.model)
                    }

                    function triggerContextMenu() {
                        allAppsRoot.openContextMenuFor(tileRect, appTile.index, appTile.model)
                    }

                    readonly property bool isCurrent: allAppsGrid.activeFocus && allAppsGrid.currentIndex === index

                    Rectangle {
                        id: tileRect
                        anchors.fill: parent
                        anchors.margins: 4
                        radius: 14
                        antialiasing: true

                        Accessible.role: Accessible.Button
                        Accessible.name: appTile.model.display || ""
                        Accessible.description: appTile.model.description || ""

                        color: appMouse.pressed
                               ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.18)
                               : (appTile.isCurrent
                                  ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.22 : 0.14)
                                  : (appMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"))
                        scale: appMouse.pressed ? 0.96 : (appMouse.containsMouse ? 1.03 : 1.0)

                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 4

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
                                text: appTile.model.description || ""
                                font.pixelSize: 10
                                color: fullRoot.secondaryText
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
                                mouse.accepted = true
                                if (mouse.button === Qt.LeftButton) {
                                    appTile.triggerLaunch()
                                } else if (mouse.button === Qt.RightButton) {
                                    appTile.triggerContextMenu()
                                }
                            }
                        }
                    }
                }
            }

            // 2. Liste Görünümü
            ListView {
                id: appsList
                anchors.fill: parent
                visible: allAppsRoot.isListView
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                currentIndex: -1

                model: plasmoidRoot.allAppsModel

                QQC2.ScrollBar.vertical: GlassScrollBar {
                    fullRoot: allAppsRoot.fullRoot
                }

                Keys.onReturnPressed: (event) => {
                    if (currentIndex >= 0 && currentIndex < count && currentItem) {
                        currentItem.triggerLaunch()
                        event.accepted = true
                    }
                }
                Keys.onEnterPressed: (event) => {
                    if (currentIndex >= 0 && currentIndex < count && currentItem) {
                        currentItem.triggerLaunch()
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
                    } else if (event.key === Qt.Key_PageUp && count > 0) {
                        currentIndex = Math.max(0, currentIndex - 6)
                        event.accepted = true
                    } else if (event.key === Qt.Key_PageDown && count > 0) {
                        currentIndex = Math.min(count - 1, currentIndex + 6)
                        event.accepted = true
                    } else if ((event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier)))
                            && currentItem && currentIndex >= 0) {
                        currentItem.triggerContextMenu()
                        event.accepted = true
                    }
                }

                delegate: Rectangle {
                    id: listRow
                    width: appsList.width
                    height: 46
                    radius: 12
                    antialiasing: true

                    required property int index
                    required property var model

                    function triggerLaunch() {
                        allAppsRoot.launchAppRow(listRow.index, listRow.model)
                    }

                    function triggerContextMenu() {
                        allAppsRoot.openContextMenuFor(listRow, listRow.index, listRow.model)
                    }

                    readonly property bool isCurrent: appsList.activeFocus && appsList.currentIndex === index

                    Accessible.role: Accessible.ListItem
                    Accessible.name: listRow.model.display || ""
                    Accessible.description: listRow.model.description || ""

                    color: listRow.isCurrent
                           ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.22 : 0.14)
                           : (listMouse.containsMouse ? fullRoot.itemHoverBg : "transparent")

                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 12

                        Kirigami.Icon {
                            implicitWidth: 28
                            implicitHeight: 28
                            source: listRow.model.decoration || "application-x-executable"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            QQC2.Label {
                                Layout.fillWidth: true
                                text: listRow.model.display || ""
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: fullRoot.primaryText
                                elide: Text.ElideRight
                            }

                            QQC2.Label {
                                Layout.fillWidth: true
                                text: listRow.model.description || ""
                                visible: text.length > 0
                                font.pixelSize: 11
                                color: fullRoot.secondaryText
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        id: listMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: (mouse) => {
                            mouse.accepted = true
                            if (mouse.button === Qt.LeftButton) {
                                listRow.triggerLaunch()
                            } else if (mouse.button === Qt.RightButton) {
                                listRow.triggerContextMenu()
                            }
                        }
                    }
                }
            }
        }

        // A–Z Alfabetik Hızlı Atlama Şeridi (Türkçe harfler dahil)
        Rectangle {
            Layout.fillHeight: true
            implicitWidth: 20
            radius: 10
            antialiasing: true
            color: fullRoot.pillBg
            border.width: 1
            border.color: fullRoot.pillBorder

            ColumnLayout {
                anchors.fill: parent
                anchors.topMargin: 4
                anchors.bottomMargin: 4
                spacing: 0

                Repeater {
                    model: allAppsRoot.alphabetLetters

                    delegate: Item {
                        id: letterCell
                        required property string modelData

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        readonly property bool isActive: allAppsRoot.activeJumpLetter === modelData

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 1
                            radius: 6
                            color: letterCell.isActive
                                   ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.25)
                                   : (letterMouse.containsMouse ? fullRoot.itemHoverBg : "transparent")
                        }

                        QQC2.Label {
                            anchors.centerIn: parent
                            text: letterCell.modelData
                            font.pixelSize: 9
                            font.weight: letterCell.isActive || letterMouse.containsMouse ? Font.Bold : Font.Medium
                            color: letterCell.isActive ? fullRoot.accentColor : fullRoot.secondaryText
                        }

                        MouseArea {
                            id: letterMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: allAppsRoot.jumpToLetter(letterCell.modelData)
                        }
                    }
                }
            }
        }
    }
}
