import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: searchPage

    property alias cfg_searchPlaceholder: placeholderField.text
    property alias cfg_webSearchEngine: searchEngineCombo.currentIndex
    property alias cfg_customSearchUrl: customUrlField.text

    Kirigami.FormLayout {
        QQC2.TextField {
            id: placeholderField
            Kirigami.FormData.label: i18n("Arama İpucu Metni:")
            Layout.preferredWidth: 260
        }

        QQC2.ComboBox {
            id: searchEngineCombo
            Kirigami.FormData.label: i18n("Web Arama Motoru:")
            model: [
                "Google",
                "DuckDuckGo",
                "Brave Search",
                "Bing",
                "Yandex",
                i18n("Özel URL Şablonu")
            ]
        }

        QQC2.TextField {
            id: customUrlField
            Kirigami.FormData.label: i18n("Özel Arama URL'si:")
            visible: searchEngineCombo.currentIndex === 5
            placeholderText: "https://kagi.com/search?q=%s"
            Layout.preferredWidth: 280
        }

        QQC2.Label {
            visible: searchEngineCombo.currentIndex === 5
            text: i18n("Sorgunun ekleneceği yeri %s ile belirtebilirsiniz.")
            font.pixelSize: 11
            opacity: 0.75
        }
    }
}
