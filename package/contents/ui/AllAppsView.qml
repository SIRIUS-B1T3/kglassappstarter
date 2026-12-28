import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

// "Tüm Uygulamalar" görünümü: her kategori başlığının altında o kategoriye ait doğrudan çalıştırılabilir uygulamalar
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

    spacing: 10

    function resetCategory() {
        selectedCategoryRow = -1
        scrollArea.contentY = 0
    }

    function focusList() {
        scrollArea.forceActiveFocus()
    }

    function openContextMenuFor(anchorItem, catModel, appRow, modelData) {
        const items = [
            {
                text: i18n("Aç"),
                icon: "system-run",
                callback: function () {
                    catModel.trigger(appRow, "", null)
                    plasmoidRoot.closeLauncher()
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
                if (act.actionId === "_kicker_favorite_remove" || act.actionId === "_kicker_favorite_add") continue
                const aId = act.actionId || ""
                const aArg = act.actionArgument
                items.push({
                    text: act.text || "",
                    icon: act.icon || "",
                    callback: function () {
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

            // row 0 = "Tüm Uygulamalar" düz alt modeli; row 1..N = sistem kategorileri
            Repeater {
                model: plasmoidRoot.rootAppsModel

                delegate: Rectangle {
                    id: catPill
                    required property int index
                    required property var model

                    // row 0'ı ("Tüm Uygulamalar") kategori hapı olarak tekrarlama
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

    // Ana Kaydırılabilir Kategorili Uygulama Bölümleri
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
                model: plasmoidRoot.rootAppsModel

                delegate: ColumnLayout {
                    id: categorySection
                    required property int index
                    required property var model

                    readonly property var catAppsModel: index > 0 ? plasmoidRoot.rootAppsModel.modelForRow(index) : null
                    readonly property bool shouldShow: index > 0
                        && catAppsModel !== null
                        && catAppsModel.count > 0
                        && (allAppsRoot.selectedCategoryRow === -1 || allAppsRoot.selectedCategoryRow === index)

                    Layout.fillWidth: true
                    visible: shouldShow
                    spacing: 6

                    // Kategori Bölüm Başlığı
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
                            text: categorySection.model.display || ""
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

                                MouseArea {
                                    id: appMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: (mouse) => {
                                        mouse.accepted = true
                                        if (mouse.button === Qt.LeftButton) {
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
}
