import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as QQC2
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: fullRoot

    required property PlasmoidItem plasmoidRoot

    // ── Merkezi Hareket Tasarım Sistemi (KDE Sistem Animasyon Hızı / Reduced Motion Uyumlu) ──
    // Profil: Akıcı ve Dengeli (Kirigami.Units.longDuration === 0 ise tüm süreler otomatik 0 ms olur)
    readonly property bool animationsEnabled: Kirigami.Units.longDuration > 0
    readonly property int animMicro: animationsEnabled ? Math.min(90, Kirigami.Units.veryShortDuration) : 0
    readonly property int animFast: animationsEnabled ? Math.min(130, Kirigami.Units.shortDuration) : 0
    readonly property int animStd: animationsEnabled ? Math.min(180, Kirigami.Units.shortDuration + 30) : 0
    readonly property int animView: animationsEnabled ? Math.min(220, Math.round(Kirigami.Units.longDuration * 0.85)) : 0

    // Pencere açılış giriş animasyonu durumu (panel kenarına bağlı yönlü hafif kayma + ölçek + opaklık)
    property bool entranceShown: false
    readonly property real entranceOffsetY: {
        if (entranceShown || !animationsEnabled) return 0
        if (Plasmoid.location === PlasmaCore.Types.TopEdge) return -10
        return 10
    }

    // Güvenli minimum ve maksimum boyut sınırları
    readonly property int minBaseWidth: 380
    readonly property int minBaseHeight: 460
    readonly property int maxBaseWidth: 820
    readonly property int maxBaseHeight: 820

    readonly property int bgStyle: plasmoidRoot.bgStyle
    readonly property int shadowPad: bgStyle === 0 ? 0 : 12

    // Dinamik yeniden boyutlandırma için canlı boyut durumu
    property int liveWidth: Math.max(minBaseWidth, Math.min(maxBaseWidth, Plasmoid.configuration.popupWidth || 480))
    property int liveHeight: Math.max(minBaseHeight, Math.min(maxBaseHeight, Plasmoid.configuration.popupHeight || 592))

    function applyLiveSize(newW, newH) {
        const clampedW = Math.max(minBaseWidth, Math.min(maxBaseWidth, Math.round(newW)))
        const clampedH = Math.max(minBaseHeight, Math.min(maxBaseHeight, Math.round(newH)))
        liveWidth = clampedW
        liveHeight = clampedH
        const totalW = clampedW + shadowPad * 2
        const totalH = clampedH + shadowPad * 2
        fullRoot.width = totalW
        fullRoot.height = totalH
        plasmoidRoot.syncDialogSize(totalW, totalH)
    }

    function commitLiveSize() {
        Plasmoid.configuration.popupWidth = liveWidth
        Plasmoid.configuration.popupHeight = liveHeight
        plasmoidRoot.positionDialog()
    }

    Connections {
        target: Plasmoid.configuration
        function onPopupWidthChanged() {
            const w = Math.max(fullRoot.minBaseWidth, Math.min(fullRoot.maxBaseWidth, Plasmoid.configuration.popupWidth || 480))
            if (Math.abs(fullRoot.liveWidth - w) > 1) fullRoot.liveWidth = w
        }
        function onPopupHeightChanged() {
            const h = Math.max(fullRoot.minBaseHeight, Math.min(fullRoot.maxBaseHeight, Plasmoid.configuration.popupHeight || 592))
            if (Math.abs(fullRoot.liveHeight - h) > 1) fullRoot.liveHeight = h
        }
    }

    Layout.minimumWidth: minBaseWidth + shadowPad * 2
    Layout.minimumHeight: minBaseHeight + shadowPad * 2
    Layout.preferredWidth: liveWidth + shadowPad * 2
    Layout.preferredHeight: liveHeight + shadowPad * 2
    Layout.maximumWidth: maxBaseWidth + shadowPad * 2
    Layout.maximumHeight: maxBaseHeight + shadowPad * 2

    implicitWidth: liveWidth + shadowPad * 2
    implicitHeight: liveHeight + shadowPad * 2

    Accessible.role: Accessible.Dialog
    Accessible.name: i18n("KGlass Uygulama Başlatıcı")

    // Navigation state: false = Ana Ekran (Uygulamalar + Önerilenler + Son Kullanılanlar), true = Tüm Uygulamalar
    property bool showingAllApps: Plasmoid.configuration.defaultView === 1
    property string searchQuery: ""
    property alias menuOverlay: cardFrame
    readonly property bool hasOpenMenu: sharedGlassMenu.isOpen

    function showGlassMenu(anchorItem, itemsList, preferAbove) {
        sharedGlassMenu.openMenu(anchorItem, itemsList, !!preferAbove)
    }

    function closeGlassMenu() {
        if (sharedGlassMenu.isOpen) {
            sharedGlassMenu.close()
        }
    }

    function showToast(text, icon) {
        sharedToast.show(text, icon)
    }

    // Sistem veya Plasma renk şemasına göre Karanlık/Aydınlık tespiti
    readonly property bool isDarkGlass: {
        const mode = Plasmoid.configuration.glassTheme
        if (mode === 1) return true
        if (mode === 2) {
            const bg = Kirigami.Theme.backgroundColor
            return (0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b) < 0.5
        }
        return false
    }

    readonly property real glassAlpha: Math.max(0.45, Math.min(0.96, Plasmoid.configuration.glassOpacity))
    readonly property int cardRadius: bgStyle === 0 ? 12 : Plasmoid.configuration.cornerRadius

    // Tema bazlı özelleştirilebilir arka plan rengi
    readonly property color resolvedBaseBg: {
        if (Plasmoid.configuration.useCustomBgColors) {
            const hex = isDarkGlass ? Plasmoid.configuration.darkBgColor : Plasmoid.configuration.lightBgColor
            if (hex && String(hex).trim().length > 0) {
                return Qt.color(hex)
            }
        }
        return isDarkGlass ? Qt.rgba(0.11, 0.13, 0.17, 1.0) : Qt.rgba(0.95, 0.96, 0.98, 1.0)
    }

    readonly property color surfaceColor: {
        const a = bgStyle === 2
                  ? Math.max(isDarkGlass ? 0.42 : 0.52, glassAlpha - 0.12)
                  : glassAlpha
        return Qt.rgba(resolvedBaseBg.r, resolvedBaseBg.g, resolvedBaseBg.b, a)
    }

    readonly property color outerBorderColor: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.15)
        : Qt.rgba(0.0, 0.0, 0.0, 0.14)
    readonly property color innerHighlightColor: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.06)
        : Qt.rgba(1.0, 1.0, 1.0, 0.74)
    readonly property color dividerColor: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.09)
        : Qt.rgba(0.0, 0.0, 0.0, 0.07)
    readonly property color footerColor: isDarkGlass
        ? Qt.rgba(0.07, 0.09, 0.12, 0.42)
        : Qt.rgba(0.86, 0.89, 0.93, 0.46)
    readonly property color primaryText: isDarkGlass ? "#F3F6FA" : "#1C2026"
    readonly property color secondaryText: isDarkGlass ? "#A4AEBC" : "#5C6573"
    readonly property color accentColor: Kirigami.Theme.highlightColor
    readonly property color pillBg: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.09)
        : Qt.rgba(1.0, 1.0, 1.0, 0.76)
    readonly property color pillHoverBg: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.17)
        : Qt.rgba(1.0, 1.0, 1.0, 0.96)
    readonly property color pillBorder: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.14)
        : Qt.rgba(0.0, 0.0, 0.0, 0.09)
    readonly property color itemHoverBg: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.12)
        : Qt.rgba(1.0, 1.0, 1.0, 0.68)

    function resetTransientState() {
        closeGlassMenu()
        if (folderOverlay.isOpen) {
            folderOverlay.closeFolder()
        }
        searchQuery = ""
        searchBar.clearText()
        if (!Plasmoid.configuration.rememberLastView) {
            showingAllApps = (Plasmoid.configuration.defaultView === 1)
            allAppsView.resetCategory()
        }
    }

    function onOpenStateChanged(isOpen) {
        if (isOpen) {
            closeGlassMenu()
            if (folderOverlay.isOpen) folderOverlay.closeFolder()
            entranceShown = false
            Qt.callLater(function () { fullRoot.entranceShown = true })
            searchBar.focusInput()
        } else {
            entranceShown = false
            resetTransientState()
        }
    }

    Component.onCompleted: {
        entranceShown = true
    }

    Connections {
        target: plasmoidRoot
        function onPopupOpenChanged() {
            fullRoot.onOpenStateChanged(plasmoidRoot.popupOpen)
        }
        function onExpandedChanged() {
            if (!plasmoidRoot.useFramelessDialog) {
                fullRoot.onOpenStateChanged(plasmoidRoot.expanded)
            }
        }
    }

    focus: true
    Keys.onEscapePressed: (event) => {
        if (sharedGlassMenu.isOpen) {
            sharedGlassMenu.close()
            event.accepted = true
        } else if (footerBar.hasPendingAction) {
            footerBar.clearPendingAction()
            event.accepted = true
        } else if (folderOverlay.isOpen) {
            folderOverlay.closeFolder()
            event.accepted = true
        } else if (searchQuery.length > 0) {
            searchQuery = ""
            searchBar.clearText()
            searchBar.focusInput()
            event.accepted = true
        } else if (showingAllApps && Plasmoid.configuration.defaultView === 0) {
            showingAllApps = false
            event.accepted = true
        } else {
            plasmoidRoot.closeLauncher()
            event.accepted = true
        }
    }
    Keys.onPressed: (event) => {
        // Ctrl+C ile seçili KRunner/arama sonucunu anında kopyala
        if ((event.modifiers & Qt.ControlModifier)
                && event.key === Qt.Key_C
                && fullRoot.searchQuery.trim().length > 0
                && !sharedGlassMenu.isOpen && !folderOverlay.isOpen) {
            searchResultsView.copyCurrentResult()
            event.accepted = true
            return
        }
        if ((event.modifiers & Qt.ControlModifier)
                && event.key >= Qt.Key_1 && event.key <= Qt.Key_9
                && !sharedGlassMenu.isOpen && !folderOverlay.isOpen) {
            pinnedGrid.launchQuickSlot(event.key - Qt.Key_1)
            event.accepted = true
            return
        }
        if (!sharedGlassMenu.isOpen
                && !folderOverlay.isOpen
                && !searchBar.hasInputFocus
                && event.text.length > 0
                && !/[\x00-\x1F\x7F]/.test(event.text)
                && (event.modifiers === Qt.NoModifier || event.modifiers === Qt.ShiftModifier)) {
            searchBar.appendText(event.text)
            event.accepted = true
        }
    }

    // 5 katmanlı yumuşak dış gölge
    Repeater {
        model: fullRoot.shadowPad > 0 ? 5 : 0
        delegate: Rectangle {
            required property int index
            readonly property real spread: (index + 1) * 2
            x: cardFrame.x - spread
            y: cardFrame.y - spread + Math.min(3, index * 0.7)
            width: cardFrame.width + spread * 2
            height: cardFrame.height + spread * 2
            radius: fullRoot.cardRadius + spread
            antialiasing: true
            color: "transparent"
            border.width: 2.5
            border.color: Qt.rgba(0, 0, 0, (fullRoot.isDarkGlass ? 0.22 : 0.095) * (1 - index / 5.2))
        }
    }

    Item {
        id: cardFrame
        anchors.fill: parent
        anchors.margins: fullRoot.shadowPad
        opacity: fullRoot.entranceShown ? 1.0 : 0.0
        scale: fullRoot.entranceShown ? 1.0 : 0.96
        transform: Translate {
            y: fullRoot.entranceOffsetY
            Behavior on y { NumberAnimation { duration: fullRoot.animView; easing.type: Easing.OutCubic } }
        }

        Behavior on opacity { NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: fullRoot.animView; easing.type: Easing.OutCubic } }

        // Stil 1: Çerçevesiz buzlu saydam kart
        Rectangle {
            anchors.fill: parent
            visible: fullRoot.bgStyle === 1
            radius: fullRoot.cardRadius
            antialiasing: true
            color: fullRoot.surfaceColor
            border.width: 1
            border.color: fullRoot.outerBorderColor

            Behavior on color { ColorAnimation { duration: fullRoot.animStd } }
            Behavior on border.color { ColorAnimation { duration: fullRoot.animStd } }

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Math.max(0, parent.radius - 1)
                antialiasing: true
                color: "transparent"
                border.width: 1
                border.color: fullRoot.innerHighlightColor

                Behavior on border.color { ColorAnimation { duration: fullRoot.animStd } }
            }
        }

        // Stil 2: Gerçek duvar kağıdı bulanıklığı
        GlassBackground {
            anchors.fill: parent
            visible: fullRoot.bgStyle === 2
            active: (plasmoidRoot.popupOpen || plasmoidRoot.expanded) && fullRoot.bgStyle === 2
            wallpaper: plasmoidRoot.wallpaperPath
            radius: fullRoot.cardRadius
            tintColor: fullRoot.surfaceColor
            outerBorderColor: fullRoot.outerBorderColor
            innerHighlightColor: fullRoot.innerHighlightColor
            blurAmount: Plasmoid.configuration.blurAmount
        }

        // 4x MSAA yuvarlatılmış maske
        Rectangle {
            id: contentMask
            anchors.fill: parent
            radius: fullRoot.cardRadius
            antialiasing: true
            smooth: true
            visible: false
            layer.enabled: true
            layer.smooth: true
            layer.samples: 4
        }

        Item {
            id: cardContent
            anchors.fill: parent
            layer.enabled: fullRoot.bgStyle !== 0
            layer.smooth: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: contentMask
                maskThresholdMin: 0.42
                maskSpreadAtMin: 0.18
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 20
                    Layout.bottomMargin: 12
                    spacing: 12

                    // Üst arama çubuğu
                    SearchBar {
                        id: searchBar
                        Layout.fillWidth: true
                        fullRoot: fullRoot
                        onQueryEdited: (text) => { fullRoot.searchQuery = text }
                        onEnterPressed: {
                            if (fullRoot.searchQuery.trim().length > 0) searchResultsView.triggerCurrent()
                        }
                        onDownPressed: {
                            if (fullRoot.searchQuery.trim().length > 0) searchResultsView.moveDown()
                            else if (fullRoot.showingAllApps) allAppsView.focusList()
                            else pinnedGrid.focusGrid()
                        }
                        onUpPressed: {
                            if (fullRoot.searchQuery.trim().length > 0) searchResultsView.moveUp()
                        }
                    }

                    // Orta içerik alanı (çapraz solma + hafif yönlü kayma geçişli görünümler)
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true

                        readonly property bool inSearch: fullRoot.searchQuery.trim().length > 0
                        readonly property bool inAllApps: !inSearch && fullRoot.showingAllApps
                        readonly property bool inHome: !inSearch && !fullRoot.showingAllApps

                        // 1. Canlı Arama Sonuçları
                        SearchResultsView {
                            id: searchResultsView
                            anchors.fill: parent
                            opacity: parent.inSearch ? 1.0 : 0.0
                            visible: opacity > 0.01
                            enabled: parent.inSearch
                            transform: Translate {
                                y: searchResultsView.parent.inSearch ? 0 : 8
                                Behavior on y { NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic } }
                            }
                            Behavior on opacity { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
                            fullRoot: fullRoot
                            plasmoidRoot: fullRoot.plasmoidRoot
                        }

                        // 2. Ana Ekran: Uygulamalar -> Önerilenler -> Son Kullanılanlar -> Yerler
                        Flickable {
                            id: homeFlickable
                            anchors.fill: parent
                            opacity: parent.inHome ? 1.0 : 0.0
                            visible: opacity > 0.01
                            enabled: parent.inHome
                            clip: true
                            interactive: pinnedGrid.dragFromGridIndex < 0 && contentHeight > height
                            contentWidth: width
                            contentHeight: homeView.implicitHeight + 6
                            boundsBehavior: Flickable.StopAtBounds
                            transform: Translate {
                                x: homeFlickable.parent.inHome ? 0 : -14
                                Behavior on x { NumberAnimation { duration: fullRoot.animView; easing.type: Easing.OutCubic } }
                            }
                            Behavior on opacity { NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic } }

                            QQC2.ScrollBar.vertical: GlassScrollBar {
                                fullRoot: fullRoot
                            }

                            ColumnLayout {
                                id: homeView
                                width: homeFlickable.width
                                spacing: 12

                                // Üst Bölüm Başlığı: Uygulamalar + Tüm Uygulamalar >
                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 2

                                    QQC2.Label {
                                        text: i18n("Uygulamalar")
                                        font.pixelSize: 15
                                        font.weight: Font.DemiBold
                                        color: fullRoot.primaryText
                                        Layout.fillWidth: true
                                    }

                                    Rectangle {
                                        id: allAppsBtn
                                        implicitWidth: allAppsBtnRow.implicitWidth + 20
                                        implicitHeight: 30
                                        radius: 10
                                        antialiasing: true
                                        color: allAppsMouse.containsMouse ? fullRoot.pillHoverBg : fullRoot.pillBg
                                        border.width: 1
                                        border.color: fullRoot.pillBorder

                                        Accessible.role: Accessible.Button
                                        Accessible.name: i18n("Tüm Uygulamalar")

                                        Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
                                        scale: allAppsMouse.pressed ? 0.96 : 1.0
                                        Behavior on scale { NumberAnimation { duration: fullRoot.animMicro; easing.type: Easing.OutCubic } }

                                        RowLayout {
                                            id: allAppsBtnRow
                                            anchors.centerIn: parent
                                            spacing: 4

                                            QQC2.Label {
                                                text: i18n("Tüm Uygulamalar")
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                                color: fullRoot.primaryText
                                            }

                                            Kirigami.Icon {
                                                source: "arrow-right"
                                                implicitWidth: 12
                                                implicitHeight: 12
                                                color: fullRoot.secondaryText
                                            }
                                        }

                                        MouseArea {
                                            id: allAppsMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: fullRoot.showingAllApps = true
                                        }
                                    }
                                }

                                // 2B Sürükle-Bırak Klasörlemeli Uygulamalar Izgarası
                                PinnedAppsGrid {
                                    id: pinnedGrid
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: implicitHeight
                                    fullRoot: fullRoot
                                    plasmoidRoot: fullRoot.plasmoidRoot
                                    onOpenFolderRequested: (id, name, apps, colorHex, autoFocusName) => {
                                        folderOverlay.openFolder(id, name, apps, colorHex, !!autoFocusName)
                                    }
                                }

                                // Özgün "Önerilenler" Bölümü (bağlamsal önerilen uygulamalar)
                                RecommendedAppsSection {
                                    Layout.fillWidth: true
                                    fullRoot: fullRoot
                                    plasmoidRoot: fullRoot.plasmoidRoot
                                }

                                // Özgün "Son / Sık Kullanılanlar" Bölümü (dosya geçmişi)
                                RecentFilesSection {
                                    Layout.fillWidth: true
                                    visible: Plasmoid.configuration.showRecentFiles
                                    fullRoot: fullRoot
                                    plasmoidRoot: fullRoot.plasmoidRoot
                                }

                                // Yerler Hızlı Erişim Şeridi
                                PlacesBar {
                                    Layout.fillWidth: true
                                    visible: Plasmoid.configuration.showPlacesBar
                                    fullRoot: fullRoot
                                    plasmoidRoot: fullRoot.plasmoidRoot
                                }
                            }
                        }

                        // 3. Kategorili Tüm Uygulamalar Görünümü
                        AllAppsView {
                            id: allAppsView
                            anchors.fill: parent
                            opacity: parent.inAllApps ? 1.0 : 0.0
                            visible: opacity > 0.01
                            enabled: parent.inAllApps
                            transform: Translate {
                                x: allAppsView.parent.inAllApps ? 0 : 14
                                Behavior on x { NumberAnimation { duration: fullRoot.animView; easing.type: Easing.OutCubic } }
                            }
                            Behavior on opacity { NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic } }
                            fullRoot: fullRoot
                            plasmoidRoot: fullRoot.plasmoidRoot
                            onBackRequested: fullRoot.showingAllApps = false
                        }
                    }
                }

                // Alt Çubuk
                FooterBar {
                    id: footerBar
                    Layout.fillWidth: true
                    fullRoot: fullRoot
                    plasmoidRoot: fullRoot.plasmoidRoot
                }
            }
        }

        // Klasör açma/düzenleme buzlu cam katmanı
        FolderOverlay {
            id: folderOverlay
            fullRoot: fullRoot
            plasmoidRoot: fullRoot.plasmoidRoot
            onRenameRequested: (folderId, newName) => pinnedGrid.renameFolder(folderId, newName)
            onColorChangeRequested: (folderId, colorHex) => pinnedGrid.setFolderColor(folderId, colorHex)
            onUngroupRequested: (folderId) => {
                pinnedGrid.ungroupFolder(folderId)
                folderOverlay.closeFolder()
                fullRoot.showToast(i18n("Klasör dağıtıldı"), "folder-open")
            }
            onReorderAppRequested: (folderId, fromIdx, toIdx) => {
                pinnedGrid.reorderFolderApp(folderId, fromIdx, toIdx)
                folderOverlay.folderApps = pinnedGrid.getFolderApps(folderId)
            }
            onRemoveAppRequested: (folderId, favId) => {
                pinnedGrid.removeAppFromFolder(folderId, favId)
                const updated = pinnedGrid.getFolderApps(folderId)
                if (updated.length <= 1) {
                    folderOverlay.closeFolder()
                } else {
                    folderOverlay.folderApps = updated
                }
            }
            onLaunchAppRequested: (sourceRow, favId) => {
                pinnedGrid.launchByRowOrFavId(sourceRow, favId)
            }
        }

        // Ortak buzlu cam bağlam & güç menüsü (z: 70, mapToGlobal tabanlı kesin konum)
        GlassMenu {
            id: sharedGlassMenu
            fullRoot: fullRoot
        }

        // Ortak buzlu cam alt bildirim (Toast, z: 85)
        GlassToast {
            id: sharedToast
            fullRoot: fullRoot
        }

        // ── 8 Yönlü Dinamik Yeniden Boyutlandırma Tutamaçları (z: 90, en üst katman) ──
        // Sağ kenar
        MouseArea {
            z: 90
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: 18
            anchors.bottomMargin: 18
            width: 10
            preventStealing: true
            cursorShape: Qt.SizeHorCursor
            property real startX: 0
            property int startW: 0
            onPressed: (mouse) => {
                startX = mapToGlobal(mouse.x, mouse.y).x
                startW = fullRoot.liveWidth
            }
            onPositionChanged: (mouse) => {
                if (!(mouse.buttons & Qt.LeftButton)) return
                fullRoot.applyLiveSize(startW + (mapToGlobal(mouse.x, mouse.y).x - startX), fullRoot.liveHeight)
            }
            onReleased: fullRoot.commitLiveSize()
        }

        // Sol kenar
        MouseArea {
            z: 90
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: 18
            anchors.bottomMargin: 18
            width: 10
            preventStealing: true
            cursorShape: Qt.SizeHorCursor
            property real startX: 0
            property int startW: 0
            onPressed: (mouse) => {
                startX = mapToGlobal(mouse.x, mouse.y).x
                startW = fullRoot.liveWidth
            }
            onPositionChanged: (mouse) => {
                if (!(mouse.buttons & Qt.LeftButton)) return
                fullRoot.applyLiveSize(startW + (startX - mapToGlobal(mouse.x, mouse.y).x), fullRoot.liveHeight)
            }
            onReleased: fullRoot.commitLiveSize()
        }

        // Üst kenar
        MouseArea {
            z: 90
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            height: 10
            preventStealing: true
            cursorShape: Qt.SizeVerCursor
            property real startY: 0
            property int startH: 0
            onPressed: (mouse) => {
                startY = mapToGlobal(mouse.x, mouse.y).y
                startH = fullRoot.liveHeight
            }
            onPositionChanged: (mouse) => {
                if (!(mouse.buttons & Qt.LeftButton)) return
                fullRoot.applyLiveSize(fullRoot.liveWidth, startH + (startY - mapToGlobal(mouse.x, mouse.y).y))
            }
            onReleased: fullRoot.commitLiveSize()
        }

        // Alt kenar
        MouseArea {
            z: 90
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            height: 10
            preventStealing: true
            cursorShape: Qt.SizeVerCursor
            property real startY: 0
            property int startH: 0
            onPressed: (mouse) => {
                startY = mapToGlobal(mouse.x, mouse.y).y
                startH = fullRoot.liveHeight
            }
            onPositionChanged: (mouse) => {
                if (!(mouse.buttons & Qt.LeftButton)) return
                fullRoot.applyLiveSize(fullRoot.liveWidth, startH + (mapToGlobal(mouse.x, mouse.y).y - startY))
            }
            onReleased: fullRoot.commitLiveSize()
        }

        // Sağ-Üst köşe
        MouseArea {
            z: 95
            anchors.top: parent.top
            anchors.right: parent.right
            width: 18
            height: 18
            preventStealing: true
            cursorShape: Qt.SizeBDiagCursor
            property point startPt: Qt.point(0, 0)
            property int startW: 0
            property int startH: 0
            onPressed: (mouse) => {
                startPt = mapToGlobal(mouse.x, mouse.y)
                startW = fullRoot.liveWidth
                startH = fullRoot.liveHeight
            }
            onPositionChanged: (mouse) => {
                if (!(mouse.buttons & Qt.LeftButton)) return
                const cur = mapToGlobal(mouse.x, mouse.y)
                fullRoot.applyLiveSize(startW + (cur.x - startPt.x), startH + (startPt.y - cur.y))
            }
            onReleased: fullRoot.commitLiveSize()
        }

        // Sol-Üst köşe
        MouseArea {
            z: 95
            anchors.top: parent.top
            anchors.left: parent.left
            width: 18
            height: 18
            preventStealing: true
            cursorShape: Qt.SizeFDiagCursor
            property point startPt: Qt.point(0, 0)
            property int startW: 0
            property int startH: 0
            onPressed: (mouse) => {
                startPt = mapToGlobal(mouse.x, mouse.y)
                startW = fullRoot.liveWidth
                startH = fullRoot.liveHeight
            }
            onPositionChanged: (mouse) => {
                if (!(mouse.buttons & Qt.LeftButton)) return
                const cur = mapToGlobal(mouse.x, mouse.y)
                fullRoot.applyLiveSize(startW + (startPt.x - cur.x), startH + (startPt.y - cur.y))
            }
            onReleased: fullRoot.commitLiveSize()
        }

        // Sağ-Alt köşe
        MouseArea {
            z: 95
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            width: 18
            height: 18
            preventStealing: true
            cursorShape: Qt.SizeFDiagCursor
            property point startPt: Qt.point(0, 0)
            property int startW: 0
            property int startH: 0
            onPressed: (mouse) => {
                startPt = mapToGlobal(mouse.x, mouse.y)
                startW = fullRoot.liveWidth
                startH = fullRoot.liveHeight
            }
            onPositionChanged: (mouse) => {
                if (!(mouse.buttons & Qt.LeftButton)) return
                const cur = mapToGlobal(mouse.x, mouse.y)
                fullRoot.applyLiveSize(startW + (cur.x - startPt.x), startH + (cur.y - startPt.y))
            }
            onReleased: fullRoot.commitLiveSize()
        }

        // Sol-Alt köşe
        MouseArea {
            z: 95
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: 18
            height: 18
            preventStealing: true
            cursorShape: Qt.SizeBDiagCursor
            property point startPt: Qt.point(0, 0)
            property int startW: 0
            property int startH: 0
            onPressed: (mouse) => {
                startPt = mapToGlobal(mouse.x, mouse.y)
                startW = fullRoot.liveWidth
                startH = fullRoot.liveHeight
            }
            onPositionChanged: (mouse) => {
                if (!(mouse.buttons & Qt.LeftButton)) return
                const cur = mapToGlobal(mouse.x, mouse.y)
                fullRoot.applyLiveSize(startW + (startPt.x - cur.x), startH + (cur.y - startPt.y))
            }
            onReleased: fullRoot.commitLiveSize()
        }
    }
}
