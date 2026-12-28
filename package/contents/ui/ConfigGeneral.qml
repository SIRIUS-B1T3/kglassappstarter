import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.iconthemes as KIconThemes
import org.kde.plasma.plasmoid

KCM.SimpleKCM {
    id: generalPage

    property string cfg_icon: "start-here-kde-symbolic"
    property alias cfg_defaultView: defaultViewCombo.currentIndex
    property alias cfg_rememberLastView: rememberViewCheck.checked
    property alias cfg_allAppsListView: listViewCheck.checked
    property alias cfg_appNameFormat: appNameFormatCombo.currentIndex
    property alias cfg_showAppSubtitles: showSubtitlesCheck.checked
    property alias cfg_maxPinnedApps: maxPinnedSpin.value
    property alias cfg_showRecentFiles: showRecentCheck.checked
    property alias cfg_showPlacesBar: showPlacesCheck.checked
    property alias cfg_maxRecentFiles: maxRecentSpin.value
    property alias cfg_recentOrdering: recentOrderingCombo.currentIndex
    property alias cfg_useFullName: useFullNameCheck.checked
    property alias cfg_showPowerButton: showPowerCheck.checked
    property alias cfg_confirmPowerActions: confirmPowerCheck.checked
    property alias cfg_showSettingsButton: showSettingsCheck.checked
    property string backupStatus: ""

    function buildBackupJson() {
        const c = Plasmoid.configuration
        return JSON.stringify({
            glassTheme: c.glassTheme,
            backgroundStyle: c.backgroundStyle,
            useCustomBgColors: c.useCustomBgColors,
            darkBgColor: c.darkBgColor,
            lightBgColor: c.lightBgColor,
            glassOpacity: c.glassOpacity,
            blurAmount: c.blurAmount,
            cornerRadius: c.cornerRadius,
            gridDensity: c.gridDensity,
            popupWidth: c.popupWidth,
            popupHeight: c.popupHeight,
            popupAlign: c.popupAlign,
            popupCorner: c.popupCorner,
            popupGap: c.popupGap,
            popupOffsetX: c.popupOffsetX,
            appFolders: c.appFolders,
            webSearchEngine: c.webSearchEngine,
            customSearchUrl: c.customSearchUrl
        }, null, 2)
    }

    function applyBackupJson(rawText) {
        try {
            const obj = JSON.parse(rawText)
            if (!obj || typeof obj !== "object") {
                backupStatus = i18n("Geçersiz JSON formatı.")
                return
            }
            const c = Plasmoid.configuration
            const keys = [
                "glassTheme", "backgroundStyle", "useCustomBgColors", "darkBgColor",
                "lightBgColor", "glassOpacity", "blurAmount", "cornerRadius", "gridDensity",
                "popupWidth", "popupHeight", "popupAlign", "popupCorner", "popupGap",
                "popupOffsetX", "appFolders", "webSearchEngine", "customSearchUrl"
            ]
            for (let i = 0; i < keys.length; i++) {
                const k = keys[i]
                if (obj[k] !== undefined) {
                    c[k] = obj[k]
                }
            }
            backupStatus = i18n("Ayarlar ve klasörler başarıyla içe aktarıldı.")
        } catch (e) {
            backupStatus = i18n("JSON ayrıştırılamadı: geçerli bir yedek metni yapıştırın.")
        }
    }

    QQC2.Dialog {
        id: backupDialog
        title: i18n("Ayar ve Klasör Yedekleme (JSON)")
        modal: true
        standardButtons: QQC2.Dialog.Close
        width: 440
        height: 360

        ColumnLayout {
            anchors.fill: parent
            spacing: 8

            QQC2.Label {
                Layout.fillWidth: true
                text: i18n("Mevcut ayarlarınızı kopyalayabilir veya daha önce aldığınız JSON yedeğini yapıştırıp uygulayabilirsiniz.")
                wrapMode: Text.WordWrap
                font.pixelSize: 12
            }

            QQC2.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                QQC2.TextArea {
                    id: backupTextArea
                    font.family: "monospace"
                    font.pixelSize: 11
                    wrapMode: TextEdit.WrapAnywhere
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                QQC2.Button {
                    text: i18n("Panoya Kopyala")
                    icon.name: "edit-copy"
                    onClicked: {
                        backupTextArea.selectAll()
                        backupTextArea.copy()
                        generalPage.backupStatus = i18n("JSON yedeği panoya kopyalandı.")
                    }
                }

                QQC2.Button {
                    text: i18n("JSON Uygula")
                    icon.name: "dialog-ok-apply"
                    onClicked: generalPage.applyBackupJson(backupTextArea.text)
                }

                Item { Layout.fillWidth: true }
            }

            QQC2.Label {
                Layout.fillWidth: true
                visible: generalPage.backupStatus.length > 0
                text: generalPage.backupStatus
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }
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
            Kirigami.FormData.label: i18n("Önerilenler:")
            text: i18n("Önerilen dosyaları göster")
        }

        QQC2.CheckBox {
            id: showPlacesCheck
            text: i18n("Sık kullanılan klasörler (Yerler) şeridini göster")
        }

        QQC2.ComboBox {
            id: recentOrderingCombo
            Kirigami.FormData.label: i18n("Önerilenler Sıralaması:")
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
            Kirigami.FormData.label: i18n("Yedekleme:")
            spacing: 8

            QQC2.Button {
                text: i18n("Ayarları Dışa / İçe Aktar (JSON)...")
                icon.name: "document-save"
                onClicked: {
                    generalPage.backupStatus = ""
                    backupTextArea.text = generalPage.buildBackupJson()
                    backupDialog.open()
                }
            }
        }
    }
}
