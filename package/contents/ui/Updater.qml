import QtQuick
import org.kde.plasma.plasma5support as P5Support

// GitHub Releases üzerinden sürüm denetimi, güncelleme, yerel yedekleme ve eski sürüme geri dönüş yöneticisi
// (SIRIUS-B1T3/kglasscontrol güncelleme alt sisteminden KGlass App Starter için uyarlanmıştır)
Item {
    id: up
    visible: false

    property string repo: "SIRIUS-B1T3/kglassappstarter"
    property string currentVersion: "1.1.11"
    property bool createBackup: false
    property var configStore: null
    property string backupDir: "~/.local/share/kglassappstarter/backups"
    property string backupsTotalSize: ""
    property bool checking: false
    property bool installing: false
    property bool needsRestart: false
    property real lastCheckAt: 0
    property string statusText: ""
    property string errorText: ""
    property var releases: []
    property var localBackups: []
    property var latestRelease: null
    property bool updateAvailable: false
    property bool _autoInstallPending: false

    readonly property string pluginId: "com.github.sirius.kglassappstarter"

    function shq(s) { return "'" + String(s || "").replace(/'/g, "'\\''") + "'" }

    // Semver karşılaştırma (3.36, v3.36, 3.36.0, release-3.36, +build uyumlu): a > b -> 1, a < b -> -1, eşit -> 0
    function compareVersions(a, b) {
        function parse(v) {
            const clean = String(v || "").trim().replace(/\+.*$/, "").replace(/^[^0-9]*/, "")
            if (!clean) return { nums: [0], pre: "" }
            const parts = clean.split("-")
            const nums = parts[0].split(".").map(function (x) {
                const n = parseInt(x, 10)
                return isNaN(n) ? 0 : n
            })
            return { nums: nums, pre: parts.length > 1 ? parts.slice(1).join("-") : "" }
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

    property var callbacks: ({})
    property int _cmdSeq: 0
    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            exec.disconnectSource(sourceName)
            const cb = up.callbacks[sourceName]
            if (cb) {
                delete up.callbacks[sourceName]
                cb(data["stdout"] || "", data["stderr"] || "", data["exit code"] || 0)
            }
        }
    }

    function run(cmd, cb) {
        _cmdSeq += 1
        const uniqueCmd = cmd + " #kg_" + _cmdSeq
        if (cb) callbacks[uniqueCmd] = cb
        exec.connectSource(uniqueCmd)
    }

    function refreshVersion(doneCb) {
        const cmd = "grep -o '\"Version\"[[:space:]]*:[[:space:]]*\"[^\"]*\"' \"$HOME/.local/share/plasma/plasmoids/" + pluginId + "/metadata.json\" 2>/dev/null | head -1 | cut -d'\"' -f4"
        run(cmd, function (out) {
            const v = (out || "").trim()
            if (v !== "" && v !== currentVersion) {
                currentVersion = v
                if (releases.length > 0) {
                    _recomputeReleaseStatus()
                }
            }
            if (doneCb) doneCb(currentVersion)
        })
    }

    function refreshBackups() {
        const cmd = "B=\"$HOME/.local/share/kglassappstarter/backups\"; "
                  + "if [ -d \"$B\" ]; then "
                  + "echo \"##total=$(du -sh \"$B\" 2>/dev/null | awk '{print $1}')\"; "
                  + "for d in \"$B\"/*/; do [ -d \"$d\" ] || continue; "
                  + "n=$(basename \"$d\"); s=$(du -sh \"$d\" 2>/dev/null | awk '{print $1}'); "
                  + "echo \"$n|$s\"; done | sort -Vr; fi"
        run(cmd, function (out) {
            const arr = []
            let tot = ""
            const lines = out.trim().split("\n")
            for (let i = 0; i < lines.length; i++) {
                const l = lines[i].trim()
                if (l.indexOf("##total=") === 0) { tot = l.substring(8).trim(); continue }
                if (l !== "") {
                    const p = l.split("|")
                    arr.push({ version: p[0], size: p.length > 1 ? p[1] : "" })
                }
            }
            backupsTotalSize = arr.length > 0 ? tot : ""
            localBackups = arr
        })
    }

    function deleteBackup(ver) {
        if (!ver || installing) return
        const safeVer = String(ver).replace(/[^A-Za-z0-9._-]/g, "_")
        if (!safeVer || safeVer === "." || safeVer === "..") return
        run("rm -rf \"$HOME/.local/share/kglassappstarter/backups/" + safeVer + "\" && echo OK", function () {
            statusText = "v" + ver + " yedeği silindi."
            refreshBackups()
        })
    }

    function deleteAllBackups() {
        if (installing) return
        run("rm -rf \"$HOME/.local/share/kglassappstarter/backups\" && echo OK", function () {
            statusText = "Tüm yerel yedekler silindi."
            refreshBackups()
        })
    }

    function openBackupDir() {
        run("mkdir -p \"$HOME/.local/share/kglassappstarter/backups\" && nohup setsid xdg-open \"$HOME/.local/share/kglassappstarter/backups\" >/dev/null 2>&1 &")
    }

    function restartPlasma(preMsg, doneMsg) {
        const warnBody = preMsg || "Güncelleme uygulanması için KDE Plasma 3 saniye içinde yeniden başlatılacak…"
        const okBody = doneMsg || ("KGlass Uygulama Başlatıcı (v" + currentVersion + ") başarıyla güncellendi ve Plasma yenilendi!")
        const helper = [
            "#!/usr/bin/env bash",
            "send_notif() {",
            "  local icon=\"$1\" title=\"$2\" body=\"$3\"",
            "  if command -v notify-send >/dev/null 2>&1; then",
            "    notify-send -a 'KGlass Uygulama Başlatıcı' -i \"$icon\" \"$title\" \"$body\" >/dev/null 2>&1 || true",
            "  else",
            "    gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications "
                + "--method org.freedesktop.Notifications.Notify 'KGlass Uygulama Başlatıcı' 0 \"$icon\" \"$title\" \"$body\" '[]' '{}' 5000 >/dev/null 2>&1 || true",
            "  fi",
            "}",
            "send_notif 'system-software-update' 'Plasma Yeniden Başlatılıyor' " + shq(warnBody),
            "sleep 3",
            "if systemctl --user is-active --quiet plasma-plasmashell 2>/dev/null; then",
            "  systemctl --user restart plasma-plasmashell",
            "else",
            "  kquitapp6 plasmashell >/dev/null 2>&1 || killall plasmashell >/dev/null 2>&1 || true",
            "  sleep 1",
            "  nohup plasmashell --no-respawn >/dev/null 2>&1 </dev/null &",
            "fi",
            "for _i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do",
            "  if gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus "
                + "--method org.freedesktop.DBus.NameHasOwner org.freedesktop.Notifications 2>/dev/null | grep -q true; then",
            "    sleep 1.5",
            "    break",
            "  fi",
            "  sleep 1",
            "done",
            "send_notif 'emblem-default' 'Güncelleme Başarılı' " + shq(okBody),
            "rm -f \"$0\""
        ].join("\n") + "\n"
        const launch = "printf '%s' " + shq(helper) + " > /tmp/kglassappstarter-restart.sh && chmod +x /tmp/kglassappstarter-restart.sh && "
                     + "(systemd-run --user --no-block --collect /usr/bin/bash /tmp/kglassappstarter-restart.sh </dev/null >/dev/null 2>&1 || "
                     + "setsid -f /usr/bin/bash /tmp/kglassappstarter-restart.sh </dev/null >/dev/null 2>&1)"
        run(launch)
    }

    property int _checkSeq: 0

    Timer {
        id: checkWatchdog
        interval: 18000
        repeat: false
        onTriggered: {
            if (up.checking) {
                up._checkSeq += 1
                up.checking = false
                up.errorText = "Sürüm denetimi zaman aşımına uğradı (bağlantınızı kontrol edin)."
                up.statusText = ""
            }
        }
    }

    function _recomputeReleaseStatus() {
        const list = releases || []
        let latest = null
        for (let k = 0; k < list.length; k++) {
            const item = list[k]
            if (item.prerelease) continue
            if (!latest || compareVersions(item.version, latest.version) > 0) {
                latest = item
            }
        }
        if (!latest && list.length > 0) {
            latest = list[0]
            for (let m = 1; m < list.length; m++) {
                if (compareVersions(list[m].version, latest.version) > 0) {
                    latest = list[m]
                }
            }
        }
        latestRelease = latest
        updateAvailable = latest !== null && compareVersions(latest.version, currentVersion) > 0
        if (list.length === 0) {
            statusText = "Bu depoda henüz yayınlanmış sürüm (release) yok."
        } else if (updateAvailable) {
            statusText = "Yeni sürüm mevcut: " + latest.tag
            if (_autoInstallPending) {
                _autoInstallPending = false
                installRelease(latest)
            }
        } else {
            statusText = "Güncelsiniz (v" + currentVersion + ")."
        }
    }

    function _applyReleaseList(list, seq) {
        if (seq !== _checkSeq) return
        checkWatchdog.stop()
        checking = false
        errorText = ""
        releases = list
        _recomputeReleaseStatus()
    }

    function _parseAtomXml(xml, cleanRepo) {
        const list = []
        const entryRe = /<entry>([\s\S]*?)<\/entry>/g
        let m
        while ((m = entryRe.exec(xml)) !== null) {
            const block = m[1]
            const linkM = /<link[^>]*href=["']([^"']*\/releases\/tag\/([^"']+))["']/.exec(block)
            if (!linkM) continue
            const tag = decodeURIComponent(linkM[2])
            const ver = tag.replace(/^[^0-9]*/, "") || tag
            const titleM = /<title[^>]*>([\s\S]*?)<\/title>/.exec(block)
            const updM = /<updated>([^<]+)<\/updated>/.exec(block)
            const title = titleM
                ? titleM[1].replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").trim()
                : tag
            list.push({
                tag: tag,
                version: ver,
                name: title || tag,
                body: "",
                publishedAt: updM ? updM[1].slice(0, 10) : "",
                downloadUrl: "https://github.com/" + cleanRepo + "/archive/refs/tags/" + encodeURIComponent(tag) + ".tar.gz",
                isZip: false,
                prerelease: false
            })
        }
        return list
    }

    function _fetchCurlFallback(cleanRepo, prevErr, seq) {
        if (seq !== _checkSeq) return
        const url = "https://github.com/" + cleanRepo + "/releases.atom"
        const cmd = "curl -fsSL -L --connect-timeout 8 --max-time 15 -A 'KGlassAppStarter' " + shq(url)
        run(cmd, function (out, err, code) {
            if (seq !== _checkSeq) return
            if (code === 0 && out && out.indexOf("<feed") >= 0) {
                try {
                    _applyReleaseList(_parseAtomXml(out, cleanRepo), seq)
                    return
                } catch (e) {}
            }
            checkWatchdog.stop()
            checking = false
            const detail = prevErr || (err ? err.trim() : ("curl hata kodu " + code))
            errorText = "Sürümler alınamadı (" + detail + ")."
            statusText = ""
        })
    }

    function _fetchAtomFallback(cleanRepo, apiErrDetail, seq) {
        if (seq !== _checkSeq) return
        const xhr = new XMLHttpRequest()
        xhr.open("GET", "https://github.com/" + cleanRepo + "/releases.atom")
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            if (seq !== _checkSeq) return
            if (xhr.status >= 200 && xhr.status < 300 && xhr.responseText && xhr.responseText.indexOf("<feed") >= 0) {
                try {
                    _applyReleaseList(_parseAtomXml(xhr.responseText, cleanRepo), seq)
                    return
                } catch (e) {}
            }
            const detail = apiErrDetail || (xhr.status === 0 ? "ağ bağlantısı yok" : ("HTTP " + xhr.status))
            _fetchCurlFallback(cleanRepo, detail, seq)
        }
        xhr.send()
    }

    function checkUpdates(autoInstall) {
        if (checking || installing) return
        const cleanRepo = String(repo || "").trim().replace(/^https?:\/\/github\.com\//, "").replace(/\.git$/, "").replace(/\/+$/, "")
        if (!/^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/.test(cleanRepo)) {
            errorText = "Geçersiz GitHub deposu: " + repo
            return
        }
        _checkSeq += 1
        const seq = _checkSeq
        checking = true
        errorText = ""
        statusText = "GitHub sürümleri denetleniyor…"
        _autoInstallPending = !!autoInstall
        lastCheckAt = Date.now()
        checkWatchdog.restart()

        const xhr = new XMLHttpRequest()
        xhr.open("GET", "https://api.github.com/repos/" + cleanRepo + "/releases?per_page=30")
        xhr.setRequestHeader("Accept", "application/vnd.github+json")
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            if (seq !== _checkSeq) return
            if (xhr.status >= 200 && xhr.status < 300 && xhr.responseText) {
                try {
                    const raw = JSON.parse(xhr.responseText)
                    if (!Array.isArray(raw)) {
                        _fetchAtomFallback(cleanRepo, (raw && raw.message) ? raw.message : "API yanıtı geçersiz", seq)
                        return
                    }
                    const list = []
                    for (let i = 0; i < raw.length; i++) {
                        const r = raw[i]
                        if (r.draft) continue
                        const tag = r.tag_name || ""
                        let dl = "https://github.com/" + cleanRepo + "/archive/refs/tags/" + encodeURIComponent(tag) + ".tar.gz"
                        let isZip = false
                        if (Array.isArray(r.assets)) {
                            for (let j = 0; j < r.assets.length; j++) {
                                const a = r.assets[j]
                                if (/\.(plasmoid|zip)$/i.test(a.name || "")) {
                                    dl = a.browser_download_url
                                    isZip = true
                                    break
                                }
                            }
                        }
                        const ver = tag.replace(/^[^0-9]*/, "") || tag
                        list.push({
                            tag: tag,
                            version: ver,
                            name: r.name || tag,
                            body: (r.body || "").trim(),
                            publishedAt: (r.published_at || "").slice(0, 10),
                            downloadUrl: dl,
                            isZip: isZip,
                            prerelease: !!r.prerelease
                        })
                    }
                    _applyReleaseList(list, seq)
                } catch (e) {
                    _fetchAtomFallback(cleanRepo, "JSON ayrıştırma hatası", seq)
                }
            } else {
                const detail = xhr.status === 403 ? "GitHub API hız sınırı (403)"
                             : (xhr.status === 0 ? "ağ bağlantısı yok" : ("HTTP " + xhr.status))
                _fetchAtomFallback(cleanRepo, detail, seq)
            }
        }
        xhr.send()
    }

    function installRelease(rel) {
        if (!rel || !rel.downloadUrl || installing) return
        if (configStore) configStore.saveNow()
        installing = true
        needsRestart = false
        errorText = ""
        statusText = rel.tag + " indiriliyor ve kuruluyor…"

        const curVer = String(currentVersion || "backup").replace(/[^A-Za-z0-9._-]/g, "_")
        const script = [
            "set -e",
            "CUR=\"$HOME/.local/share/plasma/plasmoids/" + pluginId + "\"",
            createBackup
                ? ("BROOT=\"$HOME/.local/share/kglassappstarter/backups\"; BDIR=\"$BROOT/" + curVer + "\"; "
                   + "if [ -d \"$CUR\" ] && [ ! -d \"$BDIR\" ]; then mkdir -p \"$BDIR\"; cp -a \"$CUR/.\" \"$BDIR/\"; fi; "
                   + "ls -1 \"$BROOT\" 2>/dev/null | sort -Vr | tail -n +4 | while read -r old; do [ -n \"$old\" ] && rm -rf \"$BROOT/$old\"; done")
                : ":",
            "TMP=$(mktemp -d)",
            "trap 'rm -rf \"$TMP\"' EXIT",
            "ARCH=\"$TMP/pkg\"",
            "curl -fsSL --connect-timeout 10 --max-time 60 -L -H 'User-Agent: KGlassAppStarter' " + shq(rel.downloadUrl) + " -o \"$ARCH\"",
            rel.isZip ? "mkdir -p \"$TMP/src\" && unzip -q \"$ARCH\" -d \"$TMP/src\"" : "mkdir -p \"$TMP/src\" && tar -xzf \"$ARCH\" -C \"$TMP/src\"",
            "META=$(find \"$TMP/src\" -maxdepth 4 -name metadata.json -exec grep -l '" + pluginId + "' {} + | head -1)",
            "if [ -z \"$META\" ]; then echo 'NO_META' >&2; exit 2; fi",
            "PKG=$(dirname \"$META\")",
            "kpackagetool6 -t Plasma/Applet -u \"$PKG\" >/dev/null 2>&1 || { kpackagetool6 -t Plasma/Applet -r " + pluginId + " >/dev/null 2>&1 || true; rm -rf \"$CUR\"; kpackagetool6 -t Plasma/Applet -i \"$PKG\"; }",
            "BLUR_SRC=\"$(dirname \"$PKG\")/blur\"; BLUR_CACHE=\"$HOME/.cache/kglassappstarter/blur\"; "
                + "if [ -f \"$BLUR_SRC/CMakeLists.txt\" ]; then "
                + "QT_V=$(qmake6 -query QT_VERSION 2>/dev/null || echo unknown); "
                + "H=$({ printf 'qt=%s\\n' \"$QT_V\"; for f in CMakeLists.txt kglassblur.h kglassblur.cpp qmldir; do [ -f \"$BLUR_SRC/$f\" ] && sha256sum \"$BLUR_SRC/$f\" | awk '{print $1}'; done; } | sha256sum | awk '{print $1}'); "
                + "mkdir -p \"$CUR/contents/ui/blur\" && rm -f \"$CUR/contents/ui/blur/libkglassblur.so\"; "
                + "if [ -f \"$BLUR_CACHE/libkglassappstarterblur.so\" ] && [ -f \"$BLUR_CACHE/.build_hash\" ] && [ \"$(cat \"$BLUR_CACHE/.build_hash\" 2>/dev/null)\" = \"$H\" ]; then "
                + "cp -f \"$BLUR_CACHE/libkglassappstarterblur.so\" \"$BLUR_SRC/qmldir\" \"$CUR/contents/ui/blur/\"; "
                + "elif command -v cmake >/dev/null 2>&1; then "
                + "GEN=\"\"; command -v ninja >/dev/null 2>&1 && GEN=\"-G Ninja\"; "
                + "if cmake -S \"$BLUR_SRC\" -B \"$TMP/blur-build\" $GEN -DCMAKE_BUILD_TYPE=Release >/dev/null 2>&1 && cmake --build \"$TMP/blur-build\" --parallel >/dev/null 2>&1; then "
                + "mkdir -p \"$BLUR_CACHE\" && cp -f \"$TMP/blur-build/libkglassappstarterblur.so\" \"$BLUR_CACHE/libkglassappstarterblur.so\" && printf '%s\\n' \"$H\" > \"$BLUR_CACHE/.build_hash\" && "
                + "cp -f \"$TMP/blur-build/libkglassappstarterblur.so\" \"$BLUR_SRC/qmldir\" \"$CUR/contents/ui/blur/\"; fi; fi; fi",
            "echo 'UPDATE_OK'"
        ].join("\n")

        run("bash -c " + shq(script), function (out, err, code) {
            installing = false
            refreshBackups()
            if (code === 0 && out.indexOf("UPDATE_OK") >= 0) {
                currentVersion = rel.version
                statusText = rel.tag + " kuruldu! Plasma 3 saniye içinde yeniden başlatılacak…"
                updateAvailable = false
                needsRestart = true
                restartPlasma(
                    rel.tag + " kuruldu. Değişikliklerin geçerli olması için KDE Plasma 3 saniye içinde yeniden başlatılacak…",
                    "KGlass Uygulama Başlatıcı " + rel.tag + " başarıyla kuruldu ve Plasma yenilendi!"
                )
            } else {
                errorText = "Kurulum başarısız: " + (err.trim() || ("hata kodu " + code))
                statusText = ""
            }
        })
    }

    function restoreBackup(ver) {
        if (!ver || installing) return
        if (configStore) configStore.saveNow()
        installing = true
        needsRestart = false
        errorText = ""
        statusText = "v" + ver + " yedeği geri yükleniyor…"

        const safeVer = String(ver).replace(/[^A-Za-z0-9._-]/g, "_")
        const script = [
            "set -e",
            "SRC=\"$HOME/.local/share/kglassappstarter/backups/" + safeVer + "\"",
            "CUR=\"$HOME/.local/share/plasma/plasmoids/" + pluginId + "\"",
            "if [ ! -f \"$SRC/metadata.json\" ]; then echo 'NO_BACKUP' >&2; exit 2; fi",
            "kpackagetool6 -t Plasma/Applet -u \"$SRC\" >/dev/null 2>&1 || { kpackagetool6 -t Plasma/Applet -r " + pluginId + " >/dev/null 2>&1 || true; rm -rf \"$CUR\"; kpackagetool6 -t Plasma/Applet -i \"$SRC\"; }",
            "echo 'RESTORE_OK'"
        ].join("\n")

        run("bash -c " + shq(script), function (out, err, code) {
            installing = false
            if (code === 0 && out.indexOf("RESTORE_OK") >= 0) {
                currentVersion = ver
                statusText = "v" + ver + " geri yüklendi! Plasma 3 saniye içinde yeniden başlatılacak…"
                needsRestart = true
                restartPlasma(
                    "v" + ver + " yedeği geri yüklendi. KDE Plasma 3 saniye içinde yeniden başlatılacak…",
                    "KGlass Uygulama Başlatıcı v" + ver + " sürümüne başarıyla geri döndürüldü!"
                )
            } else {
                errorText = "Geri yükleme başarısız: " + (err.trim() || ("hata kodu " + code))
                statusText = ""
            }
        })
    }

    Component.onCompleted: {
        refreshVersion()
        refreshBackups()
    }
}
