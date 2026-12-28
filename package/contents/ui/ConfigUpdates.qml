import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasmoid

KCM.SimpleKCM {
    id: updatesPage

    property alias cfg_updateRepo: repoField.text
    property bool awaitingConfirmation: false

    Updater {
        id: updater
        repo: updatesPage.cfg_updateRepo || "SIRIUS-B1T3/kglassappstarter"
        currentVersion: (Plasmoid && Plasmoid.metaData && Plasmoid.metaData.version)
                        ? Plasmoid.metaData.version
                        : "1.0.0"
        Component.onCompleted: refreshInstalledVersion()
    }

    Kirigami.FormLayout {
        QQC2.Label {
            Kirigami.FormData.label: i18n("Yüklü Sürüm:")
            text: "v" + updater.currentVersion
            font.weight: Font.DemiBold
        }

        QQC2.TextField {
            id: repoField
            Kirigami.FormData.label: i18n("Güncelleme Deposu:")
            placeholderText: "SIRIUS-B1T3/kglassappstarter"
            Layout.preferredWidth: 260
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Sürüm Denetimi:")
            spacing: 8

            QQC2.Button {
                text: updater.checking ? i18n("Denetleniyor...") : i18n("Güncellemeleri Denetle")
                icon.name: "view-refresh"
                enabled: !updater.checking && !updater.installing
                onClicked: {
                    updatesPage.awaitingConfirmation = false
                    updater.checkForUpdates()
                }
            }

            QQC2.BusyIndicator {
                running: updater.checking || updater.installing
                visible: running
                implicitWidth: 22
                implicitHeight: 22
            }
        }

        // Durum / hata mesajı
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: updater.errorText.length > 0
            type: Kirigami.MessageType.Error
            text: updater.errorText
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: updater.statusText.length > 0 && updater.errorText.length === 0
            type: updater.needsRestart ? Kirigami.MessageType.Positive : Kirigami.MessageType.Information
            text: updater.statusText
        }

        // Yeni sürüm notları ve kullanıcı onaylı kurulum akışı
        ColumnLayout {
            Layout.fillWidth: true
            visible: updater.updateAvailable
            spacing: 8

            QQC2.Label {
                text: i18n("Sürüm Notları (%1):", updater.releaseName || ("v" + updater.latestVersion))
                font.weight: Font.DemiBold
            }

            QQC2.ScrollView {
                Layout.fillWidth: true
                Layout.preferredHeight: 140

                QQC2.TextArea {
                    readOnly: true
                    wrapMode: TextEdit.WordWrap
                    text: updater.releaseNotes
                }
            }

            RowLayout {
                spacing: 8

                QQC2.Button {
                    visible: !updatesPage.awaitingConfirmation
                    text: i18n("Güncellemeyi İndir ve Kur...")
                    icon.name: "download"
                    enabled: !updater.installing
                    onClicked: updatesPage.awaitingConfirmation = true
                }

                QQC2.Button {
                    visible: updatesPage.awaitingConfirmation
                    text: i18n("Onayla ve Kur (v%1)", updater.latestVersion)
                    icon.name: "dialog-ok-apply"
                    enabled: !updater.installing
                    onClicked: {
                        updatesPage.awaitingConfirmation = false
                        updater.installApprovedUpdate()
                    }
                }

                QQC2.Button {
                    visible: updatesPage.awaitingConfirmation
                    text: i18n("İptal")
                    icon.name: "dialog-cancel"
                    onClicked: {
                        updatesPage.awaitingConfirmation = false
                        updater.cancelInstallState()
                    }
                }

                QQC2.Button {
                    visible: updater.releaseUrl.length > 0
                    text: i18n("GitHub'da Aç")
                    icon.name: "internet-web-browser"
                    onClicked: Qt.openUrlExternally(updater.releaseUrl)
                }
            }
        }
    }
}
