import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: compactRoot

    required property PlasmoidItem plasmoidRoot

    readonly property bool isOpen: plasmoidRoot.popupOpen || plasmoidRoot.expanded

    Layout.minimumWidth: Kirigami.Units.iconSizes.smallMedium
    Layout.minimumHeight: Kirigami.Units.iconSizes.smallMedium
    Layout.preferredWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.smallSpacing * 2
    Layout.preferredHeight: Kirigami.Units.iconSizes.medium + Kirigami.Units.smallSpacing * 2

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: Math.min(width, height) * 0.28
        antialiasing: true
        color: mouseArea.containsMouse || compactRoot.isOpen
               ? Qt.rgba(Kirigami.Theme.highlightColor.r,
                         Kirigami.Theme.highlightColor.g,
                         Kirigami.Theme.highlightColor.b,
                         compactRoot.isOpen ? 0.24 : 0.14)
               : "transparent"

        Behavior on color {
            ColorAnimation { duration: 150 }
        }
    }

    Kirigami.Icon {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) - Kirigami.Units.smallSpacing * 2
        height: width
        source: Plasmoid.configuration.icon || "start-here-kde-symbolic"
        active: mouseArea.containsMouse || compactRoot.isOpen
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: plasmoidRoot.toggleLauncher()
    }
}
