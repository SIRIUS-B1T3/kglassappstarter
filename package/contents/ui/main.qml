import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // stil 0 = Plasma tema çerçevesi (KWin blur), 1 = çerçevesiz buzlu kart, 2 = duvar kağıdı camı
    readonly property int bgStyle: Plasmoid.configuration.backgroundStyle
    readonly property bool useFramelessDialog: bgStyle !== 0 && !dialogFailed

    Plasmoid.backgroundHints: bgStyle === 0 ? PlasmaCore.Types.DefaultBackground : PlasmaCore.Types.NoBackground

    switchWidth: Kirigami.Units.gridUnit * 20
    switchHeight: Kirigami.Units.gridUnit * 24

    property bool popupOpen: false
    property real closedAt: 0
    property string wallpaperPath: ""
    property Item compactItem: null
    property var ownDialog: null
    property var ownContent: null
    property bool dialogFailed: false

    // Pinned / Favorite applications backed by KActivitiesStats
    readonly property Kicker.KAStatsFavoritesModel favoritesModel: Kicker.KAStatsFavoritesModel {
        id: favModel
        enabled: true
        maxFavorites: Plasmoid.configuration.maxPinnedApps
    }

    // Fallback popular/recent apps if user has no favorites pinned yet
    readonly property Kicker.RecentUsageModel recentAppsModel: Kicker.RecentUsageModel {
        id: recAppsModel
        shownItems: Kicker.RecentUsageModel.OnlyApps
        ordering: Kicker.RecentUsageModel.Popular
        favoritesModel: favModel
    }

    // All installed applications (flat & alphabetically sorted)
    readonly property Kicker.AppsModel allAppsModel: Kicker.AppsModel {
        id: appsModel
        autoPopulate: true
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        appletInterface: root
        favoritesModel: favModel
    }

    // Recently used documents ("Son Kullanılanlar")
    readonly property Kicker.RecentUsageModel recentDocsModel: Kicker.RecentUsageModel {
        id: recDocsModel
        shownItems: Kicker.RecentUsageModel.OnlyDocs
        ordering: Kicker.RecentUsageModel.Recent
    }

    // Live search powered by KRunner (applications, files, calculator, web shortcuts)
    readonly property Kicker.RunnerModel runnerModel: Kicker.RunnerModel {
        id: searchRunnerModel
        appletInterface: root
        favoritesModel: favModel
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

    Component.onCompleted: refreshWallpaper()

    // Meta / kısayol tuşuyla tetiklenince çerçevesiz pencereyi aç/kapat
    Connections {
        target: Plasmoid
        function onActivated() {
            root.toggleLauncher()
        }
    }

    function toggleLauncher() {
        if (Date.now() - root.closedAt < 180) {
            return
        }
        if (root.useFramelessDialog) {
            root.popupOpen = !root.popupOpen
        } else {
            root.expanded = !root.expanded
        }
    }

    function closeLauncher() {
        root.popupOpen = false
        root.expanded = false
    }

    Component {
        id: fullComp
        FullRepresentation {
            plasmoidRoot: root
        }
    }

    function applyDialogProps() {
        if (!ownDialog) return
        try { ownDialog.visualParent = root.compactItem } catch (e) {}
        try { ownDialog.location = Plasmoid.location } catch (e) {}
        try { ownDialog.margin = 0 } catch (e) {}
        try { ownDialog.backgroundHints = root.bgStyle === 0 ? 1 : 0 } catch (e) {}
    }

    function ensureDialog() {
        if (ownDialog || dialogFailed) return
        try {
            const d = Qt.createQmlObject(
                "import QtQuick\nimport org.kde.plasma.core as PlasmaCore\n" +
                "PlasmaCore.Dialog { type: PlasmaCore.Dialog.AppletPopup; flags: Qt.WindowStaysOnTopHint; hideOnWindowDeactivate: false }",
                root, "kglassLauncherDialog")
            const content = fullComp.createObject(root, {})
            ownContent = content
            d.mainItem = content
            d.visibleChanged.connect(function () {
                if (!d.visible) {
                    root.closedAt = Date.now()
                    if (root.popupOpen) {
                        root.popupOpen = false
                    }
                }
            })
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
                    applyDialogProps()
                    try { ownDialog.hideOnWindowDeactivate = false } catch (e) {}
                    ownDialog.visible = true
                    try { ownDialog.requestActivate() } catch (e) {}
                    armDeactivate.restart()
                    return
                }
            }
            if (!expanded) expanded = true
        } else {
            armDeactivate.stop()
            if (ownDialog && ownDialog.visible) {
                ownDialog.visible = false
            }
            if (expanded) expanded = false
        }
    }

    onExpandedChanged: {
        if (!useFramelessDialog && popupOpen !== expanded) {
            popupOpen = expanded
        }
    }

    onBgStyleChanged: {
        applyDialogProps()
        refreshWallpaper()
    }

    onCompactItemChanged: applyDialogProps()

    compactRepresentation: CompactRepresentation {
        plasmoidRoot: root
        Component.onCompleted: root.compactItem = this
    }

    fullRepresentation: FullRepresentation {
        plasmoidRoot: root
    }
}
