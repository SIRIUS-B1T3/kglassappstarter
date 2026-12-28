import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Standart 1:1 tam kare panel başlatıcı butonu — tüm hover/odak/aktif durumları Plasma teması tarafından yerel yönetilir
Item {
    id: compactRoot

    required property PlasmoidItem plasmoidRoot

    readonly property bool isVertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    // Panel yüksekliğine/genişliğine uyumlu kesin 1:1 kare boyutlandırma
    Layout.minimumWidth: Kirigami.Units.iconSizes.smallMedium
    Layout.minimumHeight: Kirigami.Units.iconSizes.smallMedium
    Layout.preferredWidth: isVertical ? width : height
    Layout.preferredHeight: isVertical ? width : height
    Layout.maximumWidth: isVertical ? Infinity : height
    Layout.maximumHeight: isVertical ? width : Infinity

    implicitWidth: Kirigami.Units.iconSizes.large
    implicitHeight: Kirigami.Units.iconSizes.large

    // Wayland + X11 akıllı konum çıpası (PlasmaCore.Dialog.visualParent bunu kullanır)
    Item {
        id: popupAnchor
        x: 0
        y: 0
        width: compactRoot.width
        height: compactRoot.height
    }

    Component.onCompleted: {
        plasmoidRoot.compactItem = compactRoot
        plasmoidRoot.popupAnchorItem = popupAnchor
    }

    PlasmaComponents.ToolButton {
        id: launcherBtn
        anchors.fill: parent
        flat: true
        checkable: false
        display: PlasmaComponents.AbstractButton.IconOnly
        icon.name: Plasmoid.configuration.icon || "start-here-kde-symbolic"
        icon.width: Math.max(Kirigami.Units.iconSizes.small, Math.round(Math.min(width, height) * 0.72))
        icon.height: icon.width

        Accessible.role: Accessible.Button
        Accessible.name: i18n("Uygulama Başlatıcı")

        onClicked: plasmoidRoot.toggleLauncher()
    }
}
