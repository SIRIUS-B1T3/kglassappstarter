import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Onay tabanlı GitHub Releases sürüm denetimi ve güncelleme yöneticisi (sessiz kurulum yapmaz)
Item {
    id: updaterRoot
    visible: false

    property string repo: "SIRIUS-B1T3/kglassappstarter"
    property string currentVersion: "1.0.0"

    property bool checking: false
    property bool installing: false
    property bool updateAvailable: false
    property bool needsRestart: false
    property string latestVersion: ""
    property string releaseName: ""
    property string releaseNotes: ""
    property string releaseUrl: ""
    property string statusText: ""
    property string errorText: ""

    property var _callbacks: ({})

    // Semver karşılaştırma: a > b -> 1, a < b -> -1, eşit -> 0
    function compareVersions(a, b) {
        function parse(v) {
            const clean = String(v || "").trim().replace(/^[vV]/, "")
            const parts = clean.split("-")
            const nums = parts[0].split(".").map(function (x) {
                const n = parseInt(x, 10)
                return isNaN(n) ? 0 : n
            })
            return { nums: nums, pre: parts.length > 1 ? parts[1] : "" }
        }
        const pa = parse(a)
        const pb = parse(b)
        const len = Math.max(pa.nums.length, pb.nums.length)
        for (let i = 0; i < len; i++) {
            const na = i < pa.nums.length ? pa.nums[i] : 0
            const nb = i < pb.nums.length ? pb.nums[i] : 0
            if (na !== nb) return na > nb ? 1 : -1
        }
        if (pa.pre === "" && pb.pre !== "") return 1
        if (pa.pre !== "" && pb.pre === "") return -1
        return pa.pre === pb.pre ? 0 : (pa.pre > pb.pre ? 1 : -1)
    }

    function safeRepoSlug() {
        const clean = String(repo || "").trim().replace(/^https?:\/\/github\.com\//, "").replace(/\.git$/, "").replace(/^\/+|\/+$/g, "")
        return /^[A-Za-z0-9._-]+\/[A-Za-z0-9._-]+$/.test(clean) ? clean : "SIRIUS-B1T3/kglassappstarter"
    }

    P5Support.DataSource {
        id: execSource
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            execSource.disconnectSource(sourceName)
            const cb = updaterRoot._callbacks[sourceName]
            if (cb) {
                delete updaterRoot._callbacks[sourceName]
                cb(data["stdout"] || "", data["stderr"] || "", data["exit code"] || 0)
            }
        }
    }

    function runCmd(cmd, cb) {
        if (cb) _callbacks[cmd] = cb
        execSource.connectSource(cmd)
    }

    function refreshInstalledVersion() {
        const cmd = "grep -o '\"Version\"[[:space:]]*:[[:space:]]*\"[^\"]*\"' \"$HOME/.local/share/plasma/plasmoids/com.github.sirius.kglassappstarter/metadata.json\" 2>/dev/null | head -1 | cut -d'\"' -f4"
        runCmd(cmd, function (out) {
            const v = (out || "").trim()
            if (v.length > 0) currentVersion = v
        })
    }

    function checkForUpdates() {
        if (checking || installing) return
        checking = true
        errorText = ""
        statusText = i18n("Güncellemeler denetleniyor...")
        updateAvailable = false
        latestVersion = ""
        releaseName = ""
        releaseNotes = ""
        releaseUrl = ""

        const slug = safeRepoSlug()
        const url = "https://api.github.com/repos/" + slug + "/releases/latest"
        const cmd = "curl -fsSL --max-time 12 -H 'Accept: application/vnd.github+json' '" + url + "'"

        runCmd(cmd, function (stdout, stderr, exitCode) {
            checking = false
            if (exitCode !== 0 || !stdout || stdout.trim().length === 0) {
                errorText = i18n("Sürüm bilgisi alınamadı. Ağ bağlantısını veya GitHub Releases sayfasını kontrol edin.")
                statusText = ""
                return
            }
            try {
                const json = JSON.parse(stdout)
                if (json.message && !json.tag_name) {
                    errorText = i18n("Yayınlanmış sürüm (GitHub Release) bulunamadı.")
                    statusText = ""
                    return
                }
                const tag = String(json.tag_name || "").trim()
                if (tag.length === 0) {
                    errorText = i18n("Geçersiz sürüm yanıtı alındı.")
                    statusText = ""
                    return
                }
                latestVersion = tag.replace(/^[vV]/, "")
                releaseName = String(json.name || tag)
                releaseNotes = String(json.body || i18n("Sürüm notu belirtilmemiş."))
                releaseUrl = String(json.html_url || ("https://github.com/" + slug + "/releases"))

                if (compareVersions(latestVersion, currentVersion) > 0) {
                    updateAvailable = true
                    statusText = i18n("Yeni sürüm mevcut: v%1 (Yüklü: v%2)", latestVersion, currentVersion)
                } else {
                    updateAvailable = false
                    statusText = i18n("Eklenti güncel (v%1).", currentVersion)
                }
            } catch (e) {
                errorText = i18n("Sürüm yanıtı ayrıştırılamadı.")
                statusText = ""
            }
        })
    }

    // Yalnızca kullanıcının açık onayıyla çağrılır
    function installApprovedUpdate() {
        if (installing || checking) return
        installing = true
        errorText = ""
        statusText = i18n("Güncelleme indiriliyor ve kuruluyor...")

        const slug = safeRepoSlug()
        const installUrl = "https://raw.githubusercontent.com/" + slug + "/main/install.sh"
        const cmd = "curl -fsSL --max-time 25 '" + installUrl + "' | bash"

        runCmd(cmd, function (stdout, stderr, exitCode) {
            installing = false
            if (exitCode !== 0) {
                errorText = i18n("Güncelleme kurulumu başarısız oldu: %1", (stderr || stdout || "").trim().slice(0, 180))
                statusText = ""
                return
            }
            needsRestart = true
            updateAvailable = false
            refreshInstalledVersion()
            statusText = i18n("Güncelleme kuruldu. Değişikliklerin etkinleşmesi için Plasma panelini yenileyin.")
        })
    }

    function cancelInstallState() {
        errorText = ""
        statusText = i18n("Güncelleme iptal edildi.")
    }
}
