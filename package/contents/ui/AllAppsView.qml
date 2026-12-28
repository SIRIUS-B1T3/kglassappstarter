import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQml
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

// "Tüm Uygulamalar" görünümü: kategorili uygulama bölümleri, Türkçe A-Z Hızlı Atlama Şeridi ve "Yeni" uygulama rozeti
ColumnLayout {
    id: allAppsRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    signal backRequested()

    // -1 = Tüm Kategoriler (bölümlere ayrılmış), >= 1 = belirli kategoriye odaklan
    property int selectedCategoryRow: -1
    property bool isListView: Plasmoid.configuration.allAppsListView
    readonly property int densityMode: Plasmoid.configuration.gridDensity
    readonly property int densityCellW: densityMode === 0 ? 90 : (densityMode === 2 ? 122 : 104)
    readonly property int densityIconSz: densityMode === 0 ? 32 : (densityMode === 2 ? 46 : 38)
    readonly property int densityCardH: densityMode === 0 ? 72 : (densityMode === 2 ? 92 : 80)

    property string activeJumpLetter: ""
    property var availableLetters: ({})
    property var knownAppSet: ({})
    property bool knownAppsInitialized: false

    readonly property var turkishAlphabet: [
        "#", "A", "B", "C", "Ç", "D", "E", "F", "G", "Ğ", "H", "I", "İ",
        "J", "K", "L", "M", "N", "O", "Ö", "P", "R", "S", "Ş", "T", "U",
        "Ü", "V", "W", "Y", "Z"
    ]

    spacing: 10

    function firstLetterKey(name) {
        const s = String(name || "").trim()
        if (s.length === 0) return "#"
        const ch = s.charAt(0).toLocaleUpperCase("tr-TR")
        if (turkishAlphabet.indexOf(ch) !== -1) return ch
        if (/[0-9]/.test(ch)) return "#"
        return "#"
    }

    function loadKnownApps() {
        const raw = Plasmoid.configuration.knownAppsJson || ""
        if (raw.length === 0) {
            knownAppsInitialized = false
            knownAppSet = ({})
            return
        }
        try {
            const arr = JSON.parse(raw)
            const map = {}
            if (Array.isArray(arr)) {
                for (let i = 0; i < arr.length; i++) map[arr[i]] = true
            }
            knownAppSet = map
            knownAppsInitialized = true
        } catch (e) {
            knownAppsInitialized = false
            knownAppSet = ({})
        }
    }

    function saveKnownApps(map) {
        knownAppSet = map
        knownAppsInitialized = true
        Plasmoid.configuration.knownAppsJson = JSON.stringify(Object.keys(map))
    }

    function isNewApp(favId) {
        if (!Plasmoid.configuration.showNewAppBadges || !knownAppsInitialized || !favId) return false
        return !knownAppSet[favId]
    }

    function markAppSeen(favId) {
        if (!favId || knownAppSet[favId]) return
        const next = Object.assign({}, knownAppSet)
        next[favId] = true
        saveKnownApps(next)
    }

    function syncLettersAndKnownApps() {
        const letters = {}
        const allIds = {}
        const flatCount = flatAppsCache.count
        for (let i = 0; i < flatCount; i++) {
            const obj = flatAppsCache.objectAt(i)
            if (!obj) continue
            if (obj.title) letters[firstLetterKey(obj.title)] = true
            if (obj.favoriteId) allIds[obj.favoriteId] = true
        }
        // Kategorilerin baş harflerini de ekle
        for (let r = 1; r < plasmoidRoot.rootAppsModel.count; r++) {
            const cat = plasmoidRoot.rootAppsModel.labelForRow(r)
            if (cat) letters[firstLetterKey(cat)] = true
        }
        availableLetters = letters

        // İlk çalıştırmada mevcut tüm kurulu uygulamaları "bilinen" olarak kaydet (yalnızca sonradan kurulanlar "Yeni" rozeti alır)
        if (!knownAppsInitialized && Object.keys(allIds).length > 0) {
            saveKnownApps(allIds)
        }
    }

    function jumpToLetter(letter) {
        if (!availableLetters[letter]) return
        activeJumpLetter = letter
        // Önce eşleşen ilk kategori bölümüne veya içerisindeki ilk uygulamaya akıcı kaydır
        for (let i = 0; i < sectionRepeater.count; i++) {
            const sec = sectionRepeater.itemAt(i)
            if (!sec || !sec.visible) continue
            const secTitle = sec.categoryName || ""
            if (firstLetterKey(secTitle) === letter || firstLetterKey(secTitle).localeCompare(letter, "tr") >= 0) {
                const targetY = Math.max(0, Math.min(scrollArea.contentHeight - scrollArea.height, sec.y))
                scrollAnim.to = targetY
                scrollAnim.restart()
                return
            }
        }
    }

    Component.onCompleted: {
        loadKnownApps()
        syncTimer.restart()
    }

    Timer {
        id: syncTimer
        interval: 60
        repeat: false
        onTriggered: allAppsRoot.syncLettersAndKnownApps()
    }

    Instantiator {
        id: flatAppsCache
        model: plasmoidRoot.allAppsModel
        delegate: QtObject {
            required property var model
            readonly property string title: model.display || ""
            readonly property string favoriteId: model.favoriteId || ""
        }
        onObjectAdded: syncTimer.restart()
        onObjectRemoved: syncTimer.restart()
    }

    NumberAnimation {
        id: scrollAnim
        target: scrollArea
        property: "contentY"
        duration: fullRoot.animView
        easing.type: Easing.OutCubic
    }

    function resetCategory() {
        selectedCategoryRow = -1
        activeJumpLetter = ""
        scrollArea.contentY = 0
    }

    function focusList() {
        scrollArea.forceActiveFocus()
    }

    function openContextMenuFor(anchorItem, catModel, appRow, modelData) {
        const favId = modelData.favoriteId || ""
        const items = [
            {
                text: i18n("Aç"),
                icon: "system-run",
                callback: function () {
                    allAppsRoot.markAppSeen(favId)
                    catModel.trigger(appRow, "", null)
                    plasmoidRoot.closeLauncher()
                }
            }
        ]

        if (favId.length > 0) {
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

        const nativeActions = modelData.actionList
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
                        allAppsRoot.markAppSeen(favId)
                        catModel.trigger(appRow, aId, aArg)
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

    // Üst Başlık: Tüm Uygulamalar + Liste/Izgara geçişi + < Geri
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

            Behavior on color { ColorAnimation { duration: fullRoot.animFast } }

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

            Behavior on color { ColorAnimation { duration: fullRoot.animFast } }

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

    // Yatay Kategori Filtre Şeridi ("Tümü" + sistem kategorileri)
    Flickable {
        id: categoryStrip
        Layout.fillWidth: true
        implicitHeight: 32
        visible: plasmoidRoot.rootAppsModel.count > 1
        clip: true
        contentWidth: categoryRow.implicitWidth
        contentHeight: height
        boundsBehavior: Flickable.StopAtBounds

        RowLayout {
            id: categoryRow
            height: parent.height
            spacing: 6

            Rectangle {
                implicitWidth: allCatLbl.implicitWidth + 18
                implicitHeight: 28
                radius: 14
                antialiasing: true

                readonly property bool isActive: allAppsRoot.selectedCategoryRow === -1
                color: isActive
                       ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.30 : 0.18)
                       : (allCatMouse.containsMouse ? fullRoot.pillHoverBg : fullRoot.pillBg)
                border.width: 1
                border.color: isActive
                              ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.45)
                              : fullRoot.pillBorder

                Behavior on color { ColorAnimation { duration: fullRoot.animFast } }

                QQC2.Label {
                    id: allCatLbl
                    anchors.centerIn: parent
                    text: i18n("Tümü")
                    font.pixelSize: 12
                    font.weight: parent.isActive ? Font.DemiBold : Font.Medium
                    color: fullRoot.primaryText
                }

                MouseArea {
                    id: allCatMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        allAppsRoot.selectedCategoryRow = -1
                        scrollArea.contentY = 0
                    }
                }
            }

            Repeater {
                model: plasmoidRoot.rootAppsModel

                delegate: Rectangle {
                    id: catPill
                    required property int index
                    required property var model

                    visible: index > 0 && (model.display || "").length > 0
                    readonly property bool isActive: allAppsRoot.selectedCategoryRow === index

                    implicitWidth: visible ? (catPillRow.implicitWidth + 16) : 0
                    implicitHeight: 28
                    radius: 14
                    antialiasing: true
                    color: isActive
                           ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.30 : 0.18)
                           : (catPillMouse.containsMouse ? fullRoot.pillHoverBg : fullRoot.pillBg)
                    border.width: 1
                    border.color: isActive
                                  ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.45)
                                  : fullRoot.pillBorder

                    Behavior on color { ColorAnimation { duration: fullRoot.animFast } }

                    RowLayout {
                        id: catPillRow
                        anchors.centerIn: parent
                        spacing: 5

                        Kirigami.Icon {
                            implicitWidth: 14
                            implicitHeight: 14
                            source: catPill.model.decoration || "applications-other"
                        }

                        QQC2.Label {
                            text: catPill.model.display || ""
                            font.pixelSize: 12
                            font.weight: catPill.isActive ? Font.DemiBold : Font.Medium
                            color: fullRoot.primaryText
                        }
                    }

                    MouseArea {
                        id: catPillMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            allAppsRoot.selectedCategoryRow = catPill.index
                            scrollArea.contentY = 0
                        }
                    }
                }
            }
        }
    }

    // Kategorili Uygulama Bölümleri + Sağ Kenarda Türkçe A-Z Hızlı Atlama Şeridi
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 4

        Flickable {
            id: scrollArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: sectionsCol.implicitHeight + 12
            boundsBehavior: Flickable.StopAtBounds

            QQC2.ScrollBar.vertical: GlassScrollBar {
                fullRoot: allAppsRoot.fullRoot
            }

            ColumnLayout {
                id: sectionsCol
                width: scrollArea.width - 10
                spacing: 14

                Repeater {
                    id: sectionRepeater
                    model: plasmoidRoot.rootAppsModel

                    delegate: ColumnLayout {
                        id: categorySection
                        required property int index
                        required property var model

                        readonly property string categoryName: model.display || ""
                        readonly property var catAppsModel: index > 0 ? plasmoidRoot.rootAppsModel.modelForRow(index) : null
                        readonly property bool shouldShow: index > 0
                            && catAppsModel !== null
                            && catAppsModel.count > 0
                            && (allAppsRoot.selectedCategoryRow === -1 || allAppsRoot.selectedCategoryRow === index)

                        Layout.fillWidth: true
                        visible: shouldShow
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 4
                            Layout.topMargin: 2
                            spacing: 7

                            Kirigami.Icon {
                                implicitWidth: 16
                                implicitHeight: 16
                                source: categorySection.model.decoration || "applications-other"
                            }

                            QQC2.Label {
                                text: categorySection.categoryName
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                color: fullRoot.primaryText
                            }

                            QQC2.Label {
                                text: "(" + (categorySection.catAppsModel ? categorySection.catAppsModel.count : 0) + ")"
                                font.pixelSize: 11
                                color: fullRoot.secondaryText
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 1
                                color: fullRoot.dividerColor
                            }
                        }

                        // 1. Kategori İçi Duyarlı Uygulama Izgarası
                        GridLayout {
                            Layout.fillWidth: true
                            visible: !allAppsRoot.isListView
                            columns: Math.max(3, Math.floor(sectionsCol.width / allAppsRoot.densityCellW))
                            columnSpacing: 4
                            rowSpacing: 4

                            Repeater {
                                model: categorySection.shouldShow ? categorySection.catAppsModel : null

                                delegate: Rectangle {
                                    id: appCard
                                    required property int index
                                    required property var model

                                    readonly property string favId: model.favoriteId || ""
                                    readonly property bool showNew: allAppsRoot.isNewApp(favId)

                                    Layout.fillWidth: true
                                    implicitHeight: Plasmoid.configuration.showAppSubtitles ? (allAppsRoot.densityCardH + 10) : allAppsRoot.densityCardH
                                    radius: 13
                                    antialiasing: true
                                    color: appMouse.pressed
                                           ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.18)
                                           : (appMouse.containsMouse ? fullRoot.itemHoverBg : "transparent")
                                    scale: appMouse.pressed ? 0.96 : (appMouse.containsMouse ? 1.03 : 1.0)

                                    Accessible.role: Accessible.Button
                                    Accessible.name: model.display || ""

                                    Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
                                    Behavior on scale { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 6
                                        spacing: 4

                                        Kirigami.Icon {
                                            Layout.alignment: Qt.AlignHCenter
                                            implicitWidth: allAppsRoot.densityIconSz
                                            implicitHeight: allAppsRoot.densityIconSz
                                            source: appCard.model.decoration || "application-x-executable"
                                        }

                                        QQC2.Label {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            text: appCard.model.display || ""
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: fullRoot.primaryText
                                            elide: Text.ElideRight
                                            maximumLineCount: 1
                                        }

                                        QQC2.Label {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            visible: Plasmoid.configuration.showAppSubtitles && text.length > 0
                                            text: appCard.model.description || ""
                                            font.pixelSize: 10
                                            color: fullRoot.secondaryText
                                            elide: Text.ElideRight
                                            maximumLineCount: 1
                                        }
                                    }

                                    // Yeni kurulan uygulama rozeti
                                    Rectangle {
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: 4
                                        visible: appCard.showNew
                                        implicitWidth: newLbl.implicitWidth + 8
                                        implicitHeight: 15
                                        radius: 7
                                        antialiasing: true
                                        color: fullRoot.accentColor

                                        QQC2.Label {
                                            id: newLbl
                                            anchors.centerIn: parent
                                            text: i18n("Yeni")
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                            color: "#FFFFFF"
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
                                                allAppsRoot.markAppSeen(appCard.favId)
                                                categorySection.catAppsModel.trigger(appCard.index, "", null)
                                                plasmoidRoot.closeLauncher()
                                            } else if (mouse.button === Qt.RightButton) {
                                                allAppsRoot.openContextMenuFor(appCard, categorySection.catAppsModel, appCard.index, appCard.model)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // 2. Kategori İçi Uygulama Listesi
                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: allAppsRoot.isListView
                            spacing: 2

                            Repeater {
                                model: categorySection.shouldShow ? categorySection.catAppsModel : null

                                delegate: Rectangle {
                                    id: appListRow
                                    required property int index
                                    required property var model

                                    readonly property string favId: model.favoriteId || ""
                                    readonly property bool showNew: allAppsRoot.isNewApp(favId)

                                    Layout.fillWidth: true
                                    implicitHeight: 42
                                    radius: 11
                                    antialiasing: true
                                    color: rowMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"

                                    Accessible.role: Accessible.ListItem
                                    Accessible.name: model.display || ""

                                    Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        spacing: 10

                                        Kirigami.Icon {
                                            implicitWidth: 26
                                            implicitHeight: 26
                                            source: appListRow.model.decoration || "application-x-executable"
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 0

                                            QQC2.Label {
                                                Layout.fillWidth: true
                                                text: appListRow.model.display || ""
                                                font.pixelSize: 13
                                                font.weight: Font.Medium
                                                color: fullRoot.primaryText
                                                elide: Text.ElideRight
                                            }

                                            QQC2.Label {
                                                Layout.fillWidth: true
                                                text: appListRow.model.description || ""
                                                visible: text.length > 0
                                                font.pixelSize: 11
                                                color: fullRoot.secondaryText
                                                elide: Text.ElideRight
                                            }
                                        }

                                        Rectangle {
                                            visible: appListRow.showNew
                                            implicitWidth: listNewLbl.implicitWidth + 10
                                            implicitHeight: 18
                                            radius: 9
                                            antialiasing: true
                                            color: fullRoot.accentColor

                                            QQC2.Label {
                                                id: listNewLbl
                                                anchors.centerIn: parent
                                                text: i18n("Yeni")
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                                color: "#FFFFFF"
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: rowMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: (mouse) => {
                                            mouse.accepted = true
                                            if (mouse.button === Qt.LeftButton) {
                                                allAppsRoot.markAppSeen(appListRow.favId)
                                                categorySection.catAppsModel.trigger(appListRow.index, "", null)
                                                plasmoidRoot.closeLauncher()
                                            } else if (mouse.button === Qt.RightButton) {
                                                allAppsRoot.openContextMenuFor(appListRow, categorySection.catAppsModel, appListRow.index, appListRow.model)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Türkçe Alfabe Uyumlu A–Z Hızlı Atlama Şeridi (tıklama ve sürükleyerek tarama destekli)
        Rectangle {
            id: jumpStrip
            Layout.fillHeight: true
            implicitWidth: 20
            radius: 10
            antialiasing: true
            visible: allAppsRoot.selectedCategoryRow === -1
            color: fullRoot.pillBg
            border.width: 1
            border.color: fullRoot.pillBorder

            ColumnLayout {
                anchors.fill: parent
                anchors.topMargin: 4
                anchors.bottomMargin: 4
                spacing: 0

                Repeater {
                    model: allAppsRoot.turkishAlphabet

                    delegate: Item {
                        required property string modelData
                        readonly property bool isAvailable: !!allAppsRoot.availableLetters[modelData]
                        readonly property bool isActive: allAppsRoot.activeJumpLetter === modelData

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 1
                            radius: 5
                            color: parent.isActive
                                   ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.28)
                                   : "transparent"
                            Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }
                        }

                        QQC2.Label {
                            anchors.centerIn: parent
                            text: parent.modelData
                            font.pixelSize: 8
                            font.weight: parent.isActive ? Font.Bold : Font.Medium
                            opacity: parent.isAvailable ? 1.0 : 0.30
                            color: parent.isActive ? fullRoot.accentColor : fullRoot.secondaryText
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                function pickAtY(py) {
                    const count = allAppsRoot.turkishAlphabet.length
                    const idx = Math.max(0, Math.min(count - 1, Math.floor((py / Math.max(1, height)) * count)))
                    allAppsRoot.jumpToLetter(allAppsRoot.turkishAlphabet[idx])
                }
                onPressed: (mouse) => pickAtY(mouse.y)
                onPositionChanged: (mouse) => {
                    if (mouse.buttons & Qt.LeftButton) pickAtY(mouse.y)
                }
            }
        }
    }
}
