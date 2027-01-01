import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Tüm kullanıcı ayarlarını ~/.config/kglassappstarter/config.json dosyasında küresel olarak saklar.
// Eklenti güncellendiğinde, eski sürüme dönüldüğünde veya panelden kaldırılıp yeniden eklendiğinde ayarlar korunur.
Item {
    id: store
    visible: false

    property var cfg: null
    property bool loaded: false
    property bool hydrating: false
    property int _cmdSeq: 0

    readonly property string configDir: "$HOME/.config/kglassappstarter"
    readonly property string configPath: "$HOME/.config/kglassappstarter/config.json"

    readonly property var keys: [
        "icon",
        "backgroundStyle", "glassTheme", "useCustomBgColors", "darkBgColor", "lightBgColor",
        "glassOpacity", "blurAmount", "blurContrast", "blurIntensity", "blurSaturation",
        "cornerRadius", "gridDensity",
        "popupWidth", "popupHeight", "popupAlign", "popupCorner", "popupGap", "popupOffsetX",
        "appFolders",
        "defaultView", "rememberLastView", "allAppsListView", "appNameFormat",
        "showAppSubtitles", "showNewAppBadges", "knownAppsJson",
        "maxPinnedApps", "showRecentFiles", "showPlacesBar",
        "placesShowHome", "placesShowDownloads", "placesShowDocuments",
        "placesShowDesktop", "placesShowTerminal", "placesShowFileManager",
        "maxRecentFiles", "recentOrdering",
        "useFullName", "showPowerButton", "showSettingsButton",
        "searchPlaceholder", "webSearchEngine", "customSearchUrl",
        "updateRepo", "autoCheckUpdates", "autoInstallUpdates", "createBackup", "dismissedVersion"
    ]

    function shq(s) { return "'" + String(s || "").replace(/'/g, "'\\''") + "'" }

    property var callbacks: ({})
    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            exec.disconnectSource(sourceName)
            const cb = store.callbacks[sourceName]
            if (cb) {
                delete store.callbacks[sourceName]
                cb(data["stdout"] || "", data["exit code"] || 0)
            }
        }
    }

    function run(cmd, cb) {
        _cmdSeq += 1
        const uniqueCmd = cmd + " #kgcfg_" + _cmdSeq
        if (cb) callbacks[uniqueCmd] = cb
        exec.connectSource(uniqueCmd)
    }

    function loadGlobal() {
        if (!cfg) return
        run("cat \"" + configPath + "\" 2>/dev/null || true", function (out) {
            const trimmed = (out || "").trim()
            if (trimmed !== "") {
                try {
                    const obj = JSON.parse(trimmed)
                    if (obj && typeof obj === "object") {
                        hydrating = true
                        for (let i = 0; i < keys.length; i++) {
                            const k = keys[i]
                            if (Object.prototype.hasOwnProperty.call(obj, k) && obj[k] !== undefined && cfg[k] !== obj[k]) {
                                try { cfg[k] = obj[k] } catch (e) {}
                            }
                        }
                        hydrating = false
                        loaded = true
                        return
                    }
                } catch (e) {
                    hydrating = false
                }
            }
            loaded = true
            saveNow()
        })
    }

    function snapshot() {
        const obj = {}
        if (!cfg) return obj
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i]
            try {
                if (cfg[k] !== undefined) obj[k] = cfg[k]
            } catch (e) {}
        }
        return obj
    }

    function saveNow() {
        if (!cfg || hydrating || !loaded) return
        const jsonStr = JSON.stringify(snapshot(), null, 2) + "\n"
        const cmd = "mkdir -p \"" + configDir + "\" && printf '%s' " + shq(jsonStr)
                  + " > \"" + configDir + "/.config.json.tmp\" && "
                  + "mv -f \"" + configDir + "/.config.json.tmp\" \"" + configPath + "\""
        run(cmd)
    }

    function scheduleSave() {
        if (!loaded || hydrating) return
        saveTimer.restart()
    }

    Timer {
        id: saveTimer
        interval: 350
        repeat: false
        onTriggered: store.saveNow()
    }

    Connections {
        target: store.cfg
        ignoreUnknownSignals: true
        function onValueChanged() { store.scheduleSave() }
    }

    Component.onCompleted: Qt.callLater(loadGlobal)
}
