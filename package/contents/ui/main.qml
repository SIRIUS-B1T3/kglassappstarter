import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // stil 0 = KDE Varsayılan (Plasma Teması), 1 = Özelleştirilebilir Cam Kart (Canlı KWin Blur)
    readonly property int bgStyle: Plasmoid.configuration.backgroundStyle === 0 ? 0 : 1
    readonly property bool useFramelessDialog: !dialogFailed

    Plasmoid.backgroundHints: bgStyle === 0 ? PlasmaCore.Types.DefaultBackground : PlasmaCore.Types.NoBackground

    // KÖK NEDEN DÜZELTMESİ: Klavye kısayolu Applet::activated() sinyalinde Plasma, varsayılan olarak
    // `expanded`'ı da değiştirir (AppletQuickItem.activationTogglesExpanded = true) ve Plasma'nın kendi
    // köşeli popup'ı açılır. Fare tıklaması bu yolu kullanmadığı için sorun yalnızca kısayolda oluşuyordu.
    activationTogglesExpanded: false

    property bool popupOpen: false
    property real closedAt: 0
    property real _lastToggleAt: 0
    property string wallpaperPath: ""
    property Item compactItem: null
    property Item popupAnchorItem: null
    property var ownDialog: null
    property var ownContent: null
    property bool dialogFailed: false
    property var blurHelper: null

    // Sabitlenmiş uygulamalar (KActivitiesStats)
    readonly property Kicker.KAStatsFavoritesModel favoritesModel: Kicker.KAStatsFavoritesModel {
        id: favModel
        enabled: true
        maxFavorites: Math.max(12, Plasmoid.configuration.maxPinnedApps)
    }

    // Önerilen / sık kullanılan uygulamalar (ayrı "Önerilenler" bölümü için)
    readonly property Kicker.RecentUsageModel recentAppsModel: Kicker.RecentUsageModel {
        id: recAppsModel
        shownItems: Kicker.RecentUsageModel.OnlyApps
        ordering: Plasmoid.configuration.recentOrdering === 1
                  ? Kicker.RecentUsageModel.Popular
                  : Kicker.RecentUsageModel.Recent
        favoritesModel: favModel
    }

    // Kök uygulama ve kategori ağacı:
    // row 0 -> "Tüm Uygulamalar" düz uygulama alt modeli (allAppsFlatModel)
    // row 1..N -> her sistem kategorisi ve modelForRow(i) ile o kategorinin doğrudan çalıştırılabilir uygulamaları
    readonly property Kicker.RootModel rootAppsModel: Kicker.RootModel {
        id: rootModelObj
        autoPopulate: true
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showRecentFolders: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        appNameFormat: Plasmoid.configuration.appNameFormat
        appletInterface: root
        favoritesModel: favModel
    }

    // Arama ve düz liste için doğrudan tüm uygulamalar alt modeli (row 0)
    readonly property var allAppsModel: rootModelObj.count > 0 ? rootModelObj.modelForRow(0) : null

    // Son / Sık kullanılan dosyalar ("Son Kullanılanlar" bölümü için)
    readonly property Kicker.RecentUsageModel recentDocsModel: Kicker.RecentUsageModel {
        id: recDocsModel
        shownItems: Kicker.RecentUsageModel.OnlyDocs
        ordering: Plasmoid.configuration.recentOrdering === 1
                  ? Kicker.RecentUsageModel.Popular
                  : Kicker.RecentUsageModel.Recent
    }

    // Menü düzenleyici (kmenuedit)
    readonly property Kicker.ProcessRunner processRunner: Kicker.ProcessRunner {
        id: procRunner
    }

    // Küresel kalıcı ayar deposu (~/.config/kglassappstarter/config.json)
    ConfigStore {
        id: cfgStore
        cfg: Plasmoid.configuration
    }

    // Arka plan güncelleme yöneticisi (kglasscontrol uyumlu)
    readonly property var updater: updaterObj
    Updater {
        id: updaterObj
        repo: Plasmoid.configuration.updateRepo || "SIRIUS-B1T3/kglassappstarter"
        currentVersion: (Plasmoid && Plasmoid.metaData && Plasmoid.metaData.version)
                        ? Plasmoid.metaData.version
                        : "1.1.11"
        createBackup: !!Plasmoid.configuration.createBackup
        configStore: cfgStore
    }

    Timer {
        id: startupUpdateTimer
        interval: 6000
        running: Plasmoid.configuration.autoCheckUpdates && cfgStore.loaded
        repeat: false
        onTriggered: updaterObj.checkUpdates(Plasmoid.configuration.autoInstallUpdates)
    }

    Timer {
        id: periodicUpdateTimer
        interval: 2 * 60 * 60 * 1000
        running: Plasmoid.configuration.autoCheckUpdates && cfgStore.loaded
        repeat: true
        onTriggered: updaterObj.checkUpdates(Plasmoid.configuration.autoInstallUpdates)
    }

    // Gizli pano yardımcısı
    TextEdit {
        id: clipboardHelper
        visible: false
    }

    function copyToClipboard(text) {
        if (!text) return
        clipboardHelper.text = String(text)
        clipboardHelper.selectAll()
        clipboardHelper.copy()
    }

    // Duvar kağıdı yolunu oku (GlassBackground için)
    readonly property string wallpaperScript: "w=$(gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript 'var o = \"\"; var ds = desktops(); for (var i = 0; i < ds.length; i++) { var d = ds[i]; d.currentConfigGroup = [\"Wallpaper\", d.wallpaperPlugin, \"General\"]; var v = d.readConfig(\"Image\"); if (v) { o = v; break } } print(o)' 2>/dev/null | grep -o \"'[^']*'\" | head -1 | tr -d \"'\"); if [ -z \"$w\" ]; then w=$(grep '^Image=' \"$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc\" 2>/dev/null | tail -1 | cut -d= -f2-); fi; w=$(echo \"$w\" | sed 's|^file://||'); if [ -d \"$w\" ]; then w=$(ls -S \"$w\"/contents/images/* 2>/dev/null | head -1); fi; printf '%s' \"$w\""

    P5Support.DataSource {
        id: wallExec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            wallExec.disconnectSource(sourceName)
            const out = (data["stdout"] || "").trim()
            if (out.length > 0 && out !== root.wallpaperPath) {
                root.wallpaperPath = out
            }
        }
    }

    function refreshWallpaper() {
        if (root.bgStyle === 2) {
            wallExec.connectSource(root.wallpaperScript)
        }
    }

    function initBlurHelper() {
        if (blurHelper) return
        try {
            blurHelper = Qt.createQmlObject(
                'import "blur" as KGlassAppStarterBlur\nKGlassAppStarterBlur.AppStarterBlurHelper {}',
                root, "kglassAppStarterBlurHelper")
        } catch (e) {
            console.warn("KGlassAppStarter: blurHelper load failed:", e)
            blurHelper = null
        }
    }

    function updateLiveBlur() {
        if (!blurHelper || !ownDialog) return
        try {
            if (root.bgStyle === 1 && ownDialog.visible) {
                const pad = 12
                const effW = ownDialog.width > 0
                             ? ownDialog.width
                             : (ownContent && ownContent.implicitWidth > 0 ? ownContent.implicitWidth : (Math.max(380, Plasmoid.configuration.popupWidth || 480) + pad * 2))
                const effH = ownDialog.height > 0
                             ? ownDialog.height
                             : (ownContent && ownContent.implicitHeight > 0 ? ownContent.implicitHeight : (Math.max(460, Plasmoid.configuration.popupHeight || 592) + pad * 2))
                const cw = Math.max(0, Math.round(effW) - pad * 2)
                const ch = Math.max(0, Math.round(effH) - pad * 2)
                const rad = Math.max(0, Math.min(40, Plasmoid.configuration.cornerRadius))
                const con = Plasmoid.configuration.blurContrast || 1.05
                const inten = Plasmoid.configuration.blurIntensity || 1.0
                const sat = Plasmoid.configuration.blurSaturation || 1.15
                blurHelper.setBlur(ownDialog, cw > 0 && ch > 0, pad, pad, cw, ch, rad, con, inten, sat)
            } else if (root.bgStyle !== 0) {
                blurHelper.setBlur(ownDialog, false, 0, 0, 0, 0, 0, 1.0, 1.0, 1.0)
            }
        } catch (e) {}
    }

    function stopBlurTimers() {
        blurSettleTimer.stop()
        themeGuard60.stop()
        themeGuard380.stop()
        themeGuard900.stop()
    }

    function scheduleThemeReapply() {
        themeGuard60.restart()
        themeGuard380.restart()
        themeGuard900.restart()
    }

    function enforceCustomBackground() {
        // Sistem teması değiştiğinde PlasmaQuick::Dialog kendi temasını ve backgroundHints'ini
        // yeniden uygulayabilir; özel kart modunda çerçevesiz cam ve KWin blur'u geri yükle.
        Plasmoid.backgroundHints = root.bgStyle === 0
            ? PlasmaCore.Types.DefaultBackground
            : PlasmaCore.Types.NoBackground
        applyDialogProps()
        if (ownDialog && ownDialog.visible) {
            updateLiveBlur()
        }
    }

    Timer {
        id: blurSettleTimer
        interval: 60
        repeat: false
        onTriggered: root.updateLiveBlur()
    }

    Timer {
        id: themeGuard60
        interval: 60
        repeat: false
        onTriggered: root.enforceCustomBackground()
    }

    Timer {
        id: themeGuard380
        interval: 380
        repeat: false
        onTriggered: root.enforceCustomBackground()
    }

    Timer {
        id: themeGuard900
        interval: 900
        repeat: false
        onTriggered: root.enforceCustomBackground()
    }

    // Sistem teması / renk şeması değiştiğinde özel kart arka planını ve blur'u kademeli (60/380/900 ms) koru
    readonly property color _watchedThemeBg: Kirigami.Theme.backgroundColor
    readonly property color _watchedThemeText: Kirigami.Theme.textColor
    on_WatchedThemeBgChanged: scheduleThemeReapply()
    on_WatchedThemeTextChanged: scheduleThemeReapply()

    Component.onCompleted: {
        initBlurHelper()
        refreshWallpaper()
    }

    // Meta / Alt+F1 kısayol tuşuyla aç/kapat
    Connections {
        target: Plasmoid
        function onActivated() {
            root.toggleLauncher()
        }
    }

    function toggleLauncher() {
        const now = Date.now()
        if (now - root._lastToggleAt < 240) {
            return
        }
        if (!root.popupOpen && now - root.closedAt < 220) {
            return
        }
        root._lastToggleAt = now
        if (root.useFramelessDialog) {
            if (root.expanded) root.expanded = false
            root.popupOpen = !root.popupOpen
        } else {
            root.expanded = !root.expanded
        }
    }

    function closeLauncher() {
        root.popupOpen = false
        root.expanded = false
    }

    // Yeniden boyutlandırma sırasında dialog pencere geometrisini doğrudan güncelle
    function syncDialogSize(totalW, totalH) {
        if (ownDialog) {
            ownDialog.width = totalW
            ownDialog.height = totalH
            updateLiveBlur()
        }
    }

    Component {
        id: emptyFullComp
        Item {
            implicitWidth: 0
            implicitHeight: 0
            width: 0
            height: 0
            visible: false
        }
    }

    Component {
        id: fullComp
        FullRepresentation {
            plasmoidRoot: root
        }
    }

    // kglasscontrol uyumlu akıllı panel hizalama, ortalama ve ekran sınır koruması
    function updateAnchor() {
        if (!compactItem || !popupAnchorItem) return
        try {
            const pt = compactItem.mapToGlobal(0, 0)
            const shadowPad = (bgStyle === 0) ? 0 : 12
            const w = (ownDialog && ownDialog.width > 0)
                      ? ownDialog.width
                      : (Math.max(380, Plasmoid.configuration.popupWidth) + shadowPad * 2)
            const scrX = Screen.virtualX
            const scrY = Screen.virtualY
            const scrW = Screen.width
            const scrH = Screen.height
            const pad = 10
            const gap = Math.max(0, Plasmoid.configuration.popupGap || 0)
            const loc = Plasmoid.location
            if (scrW <= 0 || scrH <= 0) {
                popupAnchorItem.x = 0
                popupAnchorItem.y = (loc === PlasmaCore.Types.BottomEdge) ? -gap
                                  : (loc === PlasmaCore.Types.TopEdge ? gap : 0)
                popupAnchorItem.width = compactItem.width
                popupAnchorItem.height = compactItem.height
                return
            }
            const alignMode = Plasmoid.configuration.popupAlign
            const corner = Plasmoid.configuration.popupCorner

            const btnCenterX = pt.x + compactItem.width / 2
            let targetLeftX = btnCenterX - w / 2
            let targetAnchorY = 0

            if (alignMode === 0) {
                if (loc === PlasmaCore.Types.LeftEdge || loc === PlasmaCore.Types.RightEdge) {
                    targetLeftX = btnCenterX - w / 2
                } else if (btnCenterX > scrX + scrW * 0.65) {
                    targetLeftX = pt.x + compactItem.width - w
                } else if (btnCenterX < scrX + scrW * 0.35) {
                    targetLeftX = pt.x
                } else {
                    targetLeftX = btnCenterX - w / 2
                }
            } else if (alignMode === 1) {
                targetLeftX = pt.x
            } else if (alignMode === 2) {
                targetLeftX = btnCenterX - w / 2
            } else if (alignMode === 3) {
                targetLeftX = pt.x + compactItem.width - w
            } else if (alignMode === 4) {
                const col = corner % 3
                if (col === 0) targetLeftX = scrX + pad
                else if (col === 1) targetLeftX = scrX + (scrW - w) / 2
                else targetLeftX = scrX + scrW - w - pad
            }

            targetLeftX += (Plasmoid.configuration.popupOffsetX || 0)
            const clampedX = Math.max(scrX + pad, Math.min(scrX + scrW - w - pad, targetLeftX))

            if (alignMode === 4) {
                const isTop = corner < 3
                if (isTop) {
                    targetAnchorY = (scrY + pad + gap) - pt.y
                } else {
                    const bottomEdgeY = (loc === PlasmaCore.Types.BottomEdge) ? (pt.y - gap) : (scrY + scrH - pad - gap)
                    targetAnchorY = bottomEdgeY - pt.y
                }
            } else {
                if (loc === PlasmaCore.Types.BottomEdge) targetAnchorY = -gap
                else if (loc === PlasmaCore.Types.TopEdge) targetAnchorY = gap
                else targetAnchorY = 0
            }

            if (loc === PlasmaCore.Types.LeftEdge && alignMode !== 4) {
                popupAnchorItem.x = gap
                popupAnchorItem.y = 0
            } else if (loc === PlasmaCore.Types.RightEdge && alignMode !== 4) {
                popupAnchorItem.x = -gap
                popupAnchorItem.y = 0
            } else {
                const desiredCenterX = clampedX + w / 2
                popupAnchorItem.x = Math.round(desiredCenterX - pt.x - compactItem.width / 2)
                popupAnchorItem.y = Math.round(targetAnchorY)
            }
            popupAnchorItem.width = compactItem.width
            popupAnchorItem.height = compactItem.height
        } catch (e) {
            console.warn("KGlassAppStarter: updateAnchor error:", e)
        }
    }

    function applyDialogProps() {
        if (!ownDialog) return
        try { ownDialog.visualParent = popupAnchorItem || compactItem } catch (e) {}
        let effLoc = Plasmoid.location
        if (Plasmoid.configuration.popupAlign === 4) {
            effLoc = (Plasmoid.configuration.popupCorner < 3) ? PlasmaCore.Types.TopEdge : PlasmaCore.Types.BottomEdge
        }
        try { ownDialog.location = effLoc } catch (e) {}
        try {
            ownDialog.backgroundHints = root.bgStyle === 0
                ? PlasmaCore.Dialog.StandardBackground
                : PlasmaCore.Dialog.NoBackground
        } catch (e) {}
    }

    function positionDialog() {
        if (!ownDialog || !compactItem) return
        updateAnchor()
        applyDialogProps()
    }

    function ensureDialog() {
        if (ownDialog || dialogFailed) return
        try {
            const initBg = root.bgStyle === 0
                ? "PlasmaCore.Dialog.StandardBackground"
                : "PlasmaCore.Dialog.NoBackground"
            const d = Qt.createQmlObject(
                "import QtQuick\nimport org.kde.plasma.core as PlasmaCore\n" +
                "PlasmaCore.Dialog { type: PlasmaCore.Dialog.AppletPopup; backgroundHints: " + initBg + "; flags: Qt.WindowStaysOnTopHint; hideOnWindowDeactivate: false }",
                root, "kglassLauncherDialog")
            const content = fullComp.createObject(root, {})
            ownContent = content
            d.mainItem = content
            d.visibleChanged.connect(function () {
                if (d.visible) {
                    root.applyDialogProps()
                    Qt.callLater(root.updateLiveBlur)
                    blurSettleTimer.restart()
                } else {
                    root.stopBlurTimers()
                    root.updateLiveBlur()
                    root.closedAt = Date.now()
                    if (root.popupOpen) {
                        root.popupOpen = false
                    }
                }
            })
            d.backgroundHintsChanged.connect(function () {
                const expected = root.bgStyle === 0
                    ? PlasmaCore.Dialog.StandardBackground
                    : PlasmaCore.Dialog.NoBackground
                if (d.backgroundHints !== expected) {
                    d.backgroundHints = expected
                }
                if (d.visible && root.bgStyle === 1) {
                    root.updateLiveBlur()
                    blurSettleTimer.restart()
                }
            })
            d.widthChanged.connect(root.updateLiveBlur)
            d.heightChanged.connect(root.updateLiveBlur)
            ownDialog = d
            applyDialogProps()
        } catch (e) {
            console.warn("KGlassAppStarter: frameless dialog failed, falling back to standard popup:", e)
            dialogFailed = true
        }
    }

    Timer {
        id: armDeactivate
        interval: 350
        onTriggered: {
            if (root.ownDialog && root.popupOpen) {
                try { root.ownDialog.hideOnWindowDeactivate = true } catch (e) {}
            }
        }
    }

    onPopupOpenChanged: {
        if (popupOpen) {
            refreshWallpaper()
            if (useFramelessDialog) {
                ensureDialog()
                if (ownDialog) {
                    updateAnchor()
                    applyDialogProps()
                    try { ownDialog.hideOnWindowDeactivate = false } catch (e) {}
                    ownDialog.visible = true
                    Qt.callLater(positionDialog)
                    try { ownDialog.requestActivate() } catch (e) {}
                    armDeactivate.restart()
                    return
                }
            }
            if (!expanded) expanded = true
        } else {
            armDeactivate.stop()
            stopBlurTimers()
            cfgStore.saveNow()
            if (ownDialog && ownDialog.visible) {
                ownDialog.visible = false
            }
            updateLiveBlur()
            if (expanded) expanded = false
        }
    }

    onExpandedChanged: {
        // Kısayol (Meta / özel kısayol) Plasma.Applet.activated() ile zaten toggleLauncher()'ı tetikler;
        // burada yalnızca Plasma'nın yerleşik expanded durumunu kapatıyoruz (çift tetikleme / kutu açılmasını sıfırlar).
        if (expanded) {
            expanded = false
            Qt.callLater(function () {
                if (root.expanded) root.expanded = false
            })
        }
    }

    onBgStyleChanged: {
        applyDialogProps()
        refreshWallpaper()
        updateLiveBlur()
        blurSettleTimer.restart()
    }

    onCompactItemChanged: positionDialog()
    onPopupAnchorItemChanged: positionDialog()

    Connections {
        target: Plasmoid
        function onLocationChanged() { root.positionDialog() }
    }

    Connections {
        target: Plasmoid.configuration
        function onPopupAlignChanged() { root.positionDialog() }
        function onPopupCornerChanged() { root.positionDialog() }
        function onPopupGapChanged() { root.positionDialog() }
        function onPopupOffsetXChanged() { root.positionDialog() }
        function onCornerRadiusChanged() { root.updateLiveBlur() }
        function onBlurContrastChanged() { root.updateLiveBlur() }
        function onBlurIntensityChanged() { root.updateLiveBlur() }
        function onBlurSaturationChanged() { root.updateLiveBlur() }
    }

    preferredRepresentation: compactRepresentation

    compactRepresentation: CompactRepresentation {
        plasmoidRoot: root
    }

    fullRepresentation: emptyFullComp
}
