import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

// Özelleştirilebilir Hızlı Yerler ve Araçlar çubuğu (XDG StandardPaths + güvenli başlatma)
RowLayout {
    id: placesRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    spacing: 6

    function toFileUrl(localPath) {
        if (!localPath) return ""
        const s = String(localPath)
        if (s.indexOf("://") !== -1 || s.indexOf("trash:") === 0) return s
        return "file://" + encodeURI(s)
    }

    P5Support.DataSource {
        id: toolRunner
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName) => toolRunner.disconnectSource(sourceName)
    }

    readonly property var placesList: {
        const list = []
        const cfg = Plasmoid.configuration
        if (cfg.placesShowHome) {
            list.push({
                label: i18n("Ev"),
                icon: "user-home",
                action: "url",
                target: toFileUrl(StandardPaths.writableLocation(StandardPaths.HomeLocation))
            })
        }
        if (cfg.placesShowDownloads) {
            list.push({
                label: i18n("İndirilenler"),
                icon: "folder-downloads",
                action: "url",
                target: toFileUrl(StandardPaths.writableLocation(StandardPaths.DownloadLocation))
            })
        }
        if (cfg.placesShowDocuments) {
            list.push({
                label: i18n("Belgeler"),
                icon: "folder-documents",
                action: "url",
                target: toFileUrl(StandardPaths.writableLocation(StandardPaths.DocumentsLocation))
            })
        }
        if (cfg.placesShowDesktop) {
            list.push({
                label: i18n("Masaüstü"),
                icon: "user-desktop",
                action: "url",
                target: toFileUrl(StandardPaths.writableLocation(StandardPaths.DesktopLocation))
            })
        }
        if (cfg.placesShowTerminal) {
            list.push({
                label: i18n("Terminal"),
                icon: "utilities-terminal",
                action: "terminal",
                target: ""
            })
        }
        if (cfg.placesShowFileManager) {
            list.push({
                label: i18n("Dosyalar"),
                icon: "system-file-manager",
                action: "filemanager",
                target: toFileUrl(StandardPaths.writableLocation(StandardPaths.HomeLocation))
            })
        }
        return list
    }

    visible: Plasmoid.configuration.showPlacesBar && placesList.length > 0

    Repeater {
        model: placesRoot.placesList

        delegate: Rectangle {
            id: placePill
            required property var modelData

            Layout.fillWidth: true
            implicitHeight: 30
            radius: 10
            antialiasing: true
            color: placeMouse.containsMouse ? fullRoot.pillHoverBg : fullRoot.pillBg
            border.width: 1
            border.color: fullRoot.pillBorder

            Accessible.role: Accessible.Button
            Accessible.name: modelData.label

            scale: placeMouse.pressed ? 0.96 : 1.0
            Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
            Behavior on scale { NumberAnimation { duration: fullRoot.animMicro; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 5
                width: Math.min(implicitWidth, parent.width - 10)

                Kirigami.Icon {
                    implicitWidth: 14
                    implicitHeight: 14
                    source: placePill.modelData.icon
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    text: placePill.modelData.label
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: fullRoot.primaryText
                    elide: Text.ElideRight
                    visible: placePill.width >= 68
                }
            }

            MouseArea {
                id: placeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const act = placePill.modelData.action
                    if (act === "terminal") {
                        toolRunner.connectSource("sh -c 'for t in konsole alacritty kitty foot ghostty xterm; do if command -v \"$t\" >/dev/null 2>&1; then nohup \"$t\" >/dev/null 2>&1 & break; fi; done'")
                        plasmoidRoot.closeLauncher()
                    } else if (act === "filemanager" || act === "url") {
                        const target = placePill.modelData.target
                        if (target && String(target).length > 0) {
                            Qt.openUrlExternally(target)
                            plasmoidRoot.closeLauncher()
                        }
                    }
                }
            }

            QQC2.ToolTip.visible: placeMouse.containsMouse
            QQC2.ToolTip.text: placePill.modelData.label
        }
    }
}
