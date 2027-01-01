import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

// Standart 1:1 tam kare panel başlatıcı butonu — özel hover/aktif efekti içermez
Item {
    id: compactRoot

    required property PlasmoidItem plasmoidRoot

    readonly property bool isVertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    // Panel kalınlığına uyumlu kesin 1:1 kare oran (binding loop ve 0×0 çökme korumalı)
    Layout.minimumWidth: Kirigami.Units.iconSizes.smallMedium
    Layout.minimumHeight: Kirigami.Units.iconSizes.smallMedium
    Layout.preferredWidth: isVertical ? -1 : Math.max(Layout.minimumWidth, height)
    Layout.preferredHeight: isVertical ? Math.max(Layout.minimumHeight, width) : -1
    Layout.maximumWidth: isVertical ? Infinity : Math.max(Layout.minimumWidth, height)
    Layout.maximumHeight: isVertical ? Math.max(Layout.minimumHeight, width) : Infinity

    implicitWidth: Kirigami.Units.iconSizes.large
    implicitHeight: Kirigami.Units.iconSizes.large

    // Wayland + X11 akıllı konum çıpası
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

    Kirigami.Icon {
        anchors.centerIn: parent
        width: Math.max(Kirigami.Units.iconSizes.small, Math.round(Math.min(parent.width, parent.height) * 0.78))
        height: width
        source: Plasmoid.configuration.icon || "start-here-kde-symbolic"
        active: false
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
        Accessible.name: i18n("Uygulama Başlatıcı")
        onClicked: plasmoidRoot.toggleLauncher()
    }
}
