import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Genel")
        icon: "configure"
        source: "ConfigGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Görünüm ve Konum")
        icon: "preferences-desktop-theme"
        source: "ConfigAppearance.qml"
    }
    ConfigCategory {
        name: i18n("Arama")
        icon: "search"
        source: "ConfigSearch.qml"
    }
    ConfigCategory {
        name: i18n("Güncellemeler")
        icon: "system-software-update"
        source: "ConfigUpdates.qml"
    }
}
