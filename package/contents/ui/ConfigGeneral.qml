import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: configPage

    property alias cfg_icon: iconField.text
    property alias cfg_glassTheme: themeCombo.currentIndex
    property alias cfg_glassOpacity: opacitySlider.value
    property alias cfg_cornerRadius: radiusSpin.value
    property alias cfg_maxPinnedApps: maxPinnedSpin.value
    property alias cfg_showRecentFiles: showRecentCheck.checked
    property alias cfg_maxRecentFiles: maxRecentSpin.value
    property alias cfg_useFullName: useFullNameCheck.checked
    property alias cfg_searchPlaceholder: placeholderField.text

    Kirigami.FormLayout {
        QQC2.TextField {
            id: iconField
            Kirigami.FormData.label: i18n("Panel Simgesi:")
            placeholderText: "start-here-kde-symbolic"
        }

        QQC2.ComboBox {
            id: themeCombo
            Kirigami.FormData.label: i18n("Cam Teması:")
            model: [
                i18n("Açık Buzlu Cam"),
                i18n("Koyu Buzlu Cam"),
                i18n("Otomatik (Plasma Teması)")
            ]
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Cam Saydamlığı:")

            QQC2.Slider {
                id: opacitySlider
                from: 0.50
                to: 0.96
                stepSize: 0.02
                Layout.preferredWidth: 160
            }

            QQC2.Label {
                text: Math.round(opacitySlider.value * 100) + "%"
            }
        }

        QQC2.SpinBox {
            id: radiusSpin
            Kirigami.FormData.label: i18n("Köşe Yuvarlaklığı (px):")
            from: 8
            to: 32
        }

        QQC2.SpinBox {
            id: maxPinnedSpin
            Kirigami.FormData.label: i18n("Önerilen Uygulama Sayısı:")
            from: 4
            to: 24
            stepSize: 4
        }

        QQC2.CheckBox {
            id: showRecentCheck
            Kirigami.FormData.label: i18n("Son Kullanılanlar:")
            text: i18n("Son kullanılan dosyaları göster")
        }

        QQC2.SpinBox {
            id: maxRecentSpin
            Kirigami.FormData.label: i18n("Maksimum Son Dosya:")
            enabled: showRecentCheck.checked
            from: 1
            to: 8
        }

        QQC2.CheckBox {
            id: useFullNameCheck
            Kirigami.FormData.label: i18n("Kullanıcı Adı:")
            text: i18n("Oturum adı yerine tam adı göster")
        }

        QQC2.TextField {
            id: placeholderField
            Kirigami.FormData.label: i18n("Arama İpucu Metni:")
            Layout.preferredWidth: 260
        }
    }
}
