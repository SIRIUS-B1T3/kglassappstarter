import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.iconthemes as KIconThemes
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: generalPage

    property string cfg_icon: "start-here-kde-symbolic"
    property alias cfg_defaultView: defaultViewCombo.currentIndex
    property alias cfg_rememberLastView: rememberViewCheck.checked
    property alias cfg_allAppsListView: listViewCheck.checked
    property alias cfg_appNameFormat: appNameFormatCombo.currentIndex
    property alias cfg_showAppSubtitles: showSubtitlesCheck.checked
    property alias cfg_showNewAppBadges: newBadgesCheck.checked
    property alias cfg_maxPinnedApps: maxPinnedSpin.value
    property alias cfg_showRecentFiles: showRecentCheck.checked
    property alias cfg_showPlacesBar: showPlacesCheck.checked
    property alias cfg_placesShowHome: pHomeCheck.checked
    property alias cfg_placesShowDownloads: pDownloadsCheck.checked
    property alias cfg_placesShowDocuments: pDocsCheck.checked
    property alias cfg_placesShowDesktop: pDesktopCheck.checked
    property alias cfg_placesShowTerminal: pTermCheck.checked
    property alias cfg_placesShowFileManager: pFmCheck.checked
    property alias cfg_maxRecentFiles: maxRecentSpin.value
    property alias cfg_recentOrdering: recentOrderingCombo.currentIndex
    property alias cfg_useFullName: useFullNameCheck.checked
    property alias cfg_showPowerButton: showPowerCheck.checked
    property alias cfg_confirmPowerActions: confirmPowerCheck.checked
    property alias cfg_showSettingsButton: showSettingsCheck.checked

    property string backupMessage: ""
    property bool backupIsError: false
    property var _ioCallbacks: ({})

    function shq(s) {
        return "'" + String(s || "").replace(/'/g, "'\\''") + "'"
    }

    function urlToLocalPath(fileUrl) {
        const s = String(fileUrl || "")
        if (s.indexOf("file://") === 0) {
            return decodeURIComponent(s.substring(7))
        }
        return s
    }

    P5Support.DataSource {
        id: ioExec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            ioExec.disconnectSource(sourceName)
            const cb = generalPage._ioCallbacks[sourceName]
            if (cb) {
                delete generalPage._ioCallbacks[sourceName]
                cb(data["stdout"] || "", data["stderr"] || "", data["exit code"] || 0)
            }
        }
    }

    function runIo(cmd, cb) {
        if (cb) _ioCallbacks[cmd] = cb
        ioExec.connectSource(cmd)
    }

    readonly property var backupSchema: ({
        glassTheme: "number",
        backgroundStyle: "number",
        useCustomBgColors: "boolean",
        darkBgColor: "string",
        lightBgColor: "string",
        glassOpacity: "number",
        blurAmount: "number",
        cornerRadius: "number",
        gridDensity: "number",
        popupWidth: "number",
        popupHeight: "number",
        popupAlign: "number",
        popupCorner: "number",
        popupGap: "number",
        popupOffsetX: "number",
        appFolders: "string",
        webSearchEngine: "number",
        customSearchUrl: "string",
        showPlacesBar: "boolean",
        placesShowHome: "boolean",
        placesShowDownloads: "boolean",
        placesShowDocuments: "boolean",
        placesShowDesktop: "boolean",
        placesShowTerminal: "boolean",
        placesShowFileManager: "boolean",
        showNewAppBadges: "boolean",
        confirmPowerActions: "boolean"
    })

    function buildBackupJson() {
        const c = Plasmoid.configuration
        const settings = {}
        const keys = Object.keys(backupSchema)
        for (let i = 0; i < keys.length; i++) {
            settings[keys[i]] = c[keys[i]]
        }
        return JSON.stringify({
            schemaVersion: 1,
            app: "com.github.sirius.kglassappstarter",
            exportedAt: new Date().toISOString(),
            settings: settings
        }, null, 2)
    }

    // Atomik şema doğrulamalı geri yükleme: geçersiz dosyada hiçbir ayar değiştirilmez
    function validateAndApplyBackup(rawText) {
        try {
            const parsed = JSON.parse(rawText)
            if (!parsed || typeof parsed !== "object") {
                backupIsError = true
                backupMessage = i18n("Geçersiz JSON dosyası.")
                return false
            }
            if (parsed.schemaVersion !== 1 || !parsed.settings || typeof parsed.settings !== "object") {
                backupIsError = true
                backupMessage = i18n("Desteklenmeyen yedek şeması (schemaVersion: 1 bekleniyor).")
                return false
            }

            const src = parsed.settings
            const validated = {}
            const keys = Object.keys(backupSchema)
            let count = 0
            for (let i = 0; i < keys.length; i++) {
                const k = keys[i]
                if (src[k] !== undefined) {
                    if (typeof src[k] !== backupSchema[k]) {
                        backupIsError = true
                        backupMessage = i18n("'%1' alanı için geçersiz veri tipi; mevcut ayarlar korundu.", k)
                        return false
                    }
                    validated[k] = src[k]
                    count += 1
                }
            }
            if (count === 0) {
                backupIsError = true
                backupMessage = i18n("Yedek dosyasında uygulanabilir ayar bulunamadı.")
                return false
            }

            const c = Plasmoid.configuration
            const applyKeys = Object.keys(validated)
            for (let i = 0; i < applyKeys.length; i++) {
                c[applyKeys[i]] = validated[applyKeys[i]]
            }
            backupIsError = false
            backupMessage = i18n("%1 ayar başarıyla geri yüklendi.", applyKeys.length)
            return true
        } catch (e) {
            backupIsError = true
            backupMessage = i18n("JSON ayrıştırılamadı; mevcut ayarlar değiştirilmedi.")
            return false
        }
    }

    // Yerel KDE Plasma görsel sistem simge seçicisi
    KIconThemes.IconDialog {
        id: iconDialog
        onIconNameChanged: {
            if (iconName && iconName.length > 0) {
                generalPage.cfg_icon = iconName
            }
        }
    }

    FileDialog {
        id: exportDialog
        title: i18n("Ayarları JSON Olarak Dışa Aktar")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        nameFilters: [i18n("JSON Dosyaları (*.json)")]
        onAccepted: {
            const path = generalPage.urlToLocalPath(selectedFile)
            const b64 = Qt.btoa(unescape(encodeURIComponent(generalPage.buildBackupJson())))
            const cmd = "printf '%s' " + generalPage.shq(b64) + " | base64 -d > " + generalPage.shq(path)
            generalPage.runIo(cmd, function (out, err, code) {
                if (code === 0) {
                    generalPage.backupIsError = false
                    generalPage.backupMessage = i18n("Ayarlar dışa aktarıldı: %1", path)
                } else {
                    generalPage.backupIsError = true
                    generalPage.backupMessage = i18n("Dosyaya yazılamadı: %1", err.trim())
                }
            })
        }
    }

    FileDialog {
        id: importDialog
        title: i18n("JSON Yedeğinden Geri Yükle")
        fileMode: FileDialog.OpenFile
        nameFilters: [i18n("JSON Dosyaları (*.json)")]
        onAccepted: {
            const path = generalPage.urlToLocalPath(selectedFile)
            const cmd = "cat " + generalPage.shq(path)
            generalPage.runIo(cmd, function (out, err, code) {
                if (code !== 0 || !out) {
                    generalPage.backupIsError = true
                    generalPage.backupMessage = i18n("Yedek dosyası okunamadı.")
                    return
                }
                generalPage.validateAndApplyBackup(out)
            })
        }
    }

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18n("Panel Simgesi:")
            spacing: 8

            QQC2.Button {
                implicitWidth: 42
                implicitHeight: 42
                onClicked: iconDialog.open()

                contentItem: Kirigami.Icon {
                    source: generalPage.cfg_icon || "start-here-kde-symbolic"
                }

                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.text: i18n("Sistem simge seçicisini aç")
            }

            QQC2.Button {
                text: i18n("Simge Seç...")
                icon.name: "preferences-desktop-icons"
                onClicked: iconDialog.open()
            }

            QQC2.Button {
                text: i18n("Sıfırla")
                icon.name: "edit-undo"
                enabled: generalPage.cfg_icon !== "start-here-kde-symbolic"
                onClicked: generalPage.cfg_icon = "start-here-kde-symbolic"
            }
        }

        QQC2.ComboBox {
            id: defaultViewCombo
            Kirigami.FormData.label: i18n("Varsayılan Görünüm:")
            model: [
                i18n("Ana Ekran (Uygulamalar ve Önerilenler)"),
                i18n("Tüm Uygulamalar")
            ]
        }

        QQC2.CheckBox {
            id: rememberViewCheck
            text: i18n("Kapanırken son açık görünümü hatırla")
        }

        QQC2.CheckBox {
            id: listViewCheck
            Kirigami.FormData.label: i18n("Tüm Uygulamalar:")
            text: i18n("Varsayılan olarak liste görünümünde aç")
        }

        QQC2.CheckBox {
            id: newBadgesCheck
            text: i18n("Yeni kurulan uygulamalarda 'Yeni' rozeti göster")
        }

        QQC2.ComboBox {
            id: appNameFormatCombo
            Kirigami.FormData.label: i18n("Uygulama Adı Biçimi:")
            model: [
                i18n("Yalnızca Ad"),
                i18n("Yalnızca Genel Ad"),
                i18n("Ad (Genel Ad)"),
                i18n("Genel Ad (Ad)")
            ]
        }

        QQC2.CheckBox {
            id: showSubtitlesCheck
            text: i18n("Izgarada uygulama alt başlığını göster")
        }

        QQC2.SpinBox {
            id: maxPinnedSpin
            Kirigami.FormData.label: i18n("Ana Ekran Uygulama Sayısı:")
            from: 4
            to: 24
            stepSize: 4
        }

        QQC2.CheckBox {
            id: showRecentCheck
            Kirigami.FormData.label: i18n("Son Kullanılanlar:")
            text: i18n("Son/sık kullanılan dosyaları göster")
        }

        QQC2.ComboBox {
            id: recentOrderingCombo
            Kirigami.FormData.label: i18n("Dosya Geçmişi Sıralaması:")
            enabled: showRecentCheck.checked
            model: [
                i18n("Son Kullanılanlar"),
                i18n("Sık Kullanılanlar")
            ]
        }

        QQC2.SpinBox {
            id: maxRecentSpin
            Kirigami.FormData.label: i18n("Maksimum Dosya Sayısı:")
            enabled: showRecentCheck.checked
            from: 1
            to: 8
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Hızlı Yerler Çubuğu")
        }

        QQC2.CheckBox {
            id: showPlacesCheck
            Kirigami.FormData.label: i18n("Hızlı Yerler:")
            text: i18n("Hızlı yerler ve araçlar çubuğunu göster")
        }

        GridLayout {
            columns: 3
            columnSpacing: 12
            rowSpacing: 4
            enabled: showPlacesCheck.checked

            QQC2.CheckBox { id: pHomeCheck; text: i18n("Ev") }
            QQC2.CheckBox { id: pDownloadsCheck; text: i18n("İndirilenler") }
            QQC2.CheckBox { id: pDocsCheck; text: i18n("Belgeler") }
            QQC2.CheckBox { id: pDesktopCheck; text: i18n("Masaüstü") }
            QQC2.CheckBox { id: pTermCheck; text: i18n("Terminal") }
            QQC2.CheckBox { id: pFmCheck; text: i18n("Dosya Yöneticisi") }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Alt Çubuk ve Yedekleme")
        }

        QQC2.CheckBox {
            id: useFullNameCheck
            Kirigami.FormData.label: i18n("Alt Çubuk:")
            text: i18n("Oturum adı yerine tam adı göster")
        }

        QQC2.CheckBox {
            id: showPowerCheck
            text: i18n("Güç ve oturum düğmesini göster")
        }

        QQC2.CheckBox {
            id: confirmPowerCheck
            enabled: showPowerCheck.checked
            text: i18n("Kapat / Yeniden Başlat / Oturumu Kapat için onay iste")
        }

        QQC2.CheckBox {
            id: showSettingsCheck
            text: i18n("Sistem Ayarları düğmesini göster")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Ayar Yedekleme:")
            spacing: 8

            QQC2.Button {
                text: i18n("Yedekle (Dışa Aktar)...")
                icon.name: "document-save"
                onClicked: exportDialog.open()
            }

            QQC2.Button {
                text: i18n("Geri Yükle (İçe Aktar)...")
                icon.name: "document-open"
                onClicked: importDialog.open()
            }
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: generalPage.backupMessage.length > 0
            type: generalPage.backupIsError ? Kirigami.MessageType.Error : Kirigami.MessageType.Positive
            text: generalPage.backupMessage
        }
    }
}
