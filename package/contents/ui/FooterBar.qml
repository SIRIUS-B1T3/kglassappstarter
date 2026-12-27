import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.kcmutils as KCM
import org.kde.plasma.private.sessions as Sessions

Rectangle {
    id: footerRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    implicitHeight: 54
    color: fullRoot.footerColor

    // Top subtle hairline divider
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: fullRoot.dividerColor
    }

    KCoreAddons.KUser {
        id: kuser
    }

    Sessions.SessionManagement {
        id: sessionManager
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 22
        anchors.rightMargin: 18
        spacing: 10

        // User avatar + username pill (opens KDE User settings on click)
        Rectangle {
            implicitWidth: userRow.implicitWidth + 14
            implicitHeight: 38
            radius: 19
            antialiasing: true
            color: userMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"

            Behavior on color { ColorAnimation { duration: 120 } }

            RowLayout {
                id: userRow
                anchors.centerIn: parent
                spacing: 10

                // Anti-aliased circular user avatar (4x MSAA smooth mask)
                Item {
                    id: avatarBox
                    implicitWidth: 30
                    implicitHeight: 30

                    Rectangle {
                        id: avatarMask
                        anchors.fill: parent
                        radius: width / 2
                        antialiasing: true
                        smooth: true
                        visible: false
                        layer.enabled: true
                        layer.smooth: true
                        layer.samples: 4
                    }

                    Image {
                        id: avatarImage
                        anchors.fill: parent
                        source: kuser.faceIconUrl
                        fillMode: Image.PreserveAspectCrop
                        visible: false
                        asynchronous: true
                        cache: false
                        smooth: true
                        mipmap: true
                        antialiasing: true
                        sourceSize.width: 96
                        sourceSize.height: 96
                    }

                    MultiEffect {
                        anchors.fill: parent
                        source: avatarImage
                        smooth: true
                        antialiasing: true
                        maskEnabled: true
                        maskSource: avatarMask
                        maskThresholdMin: 0.42
                        maskSpreadAtMin: 0.18
                        visible: avatarImage.status === Image.Ready
                    }

                    // Fallback icon if user has no avatar image set
                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        antialiasing: true
                        visible: avatarImage.status !== Image.Ready
                        color: fullRoot.pillBg
                        border.width: 1
                        border.color: fullRoot.pillBorder

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            source: "user-identity"
                            implicitWidth: 18
                            implicitHeight: 18
                            color: fullRoot.secondaryText
                        }
                    }
                }

                QQC2.Label {
                    text: {
                        if (Plasmoid.configuration.useFullName && kuser.fullName.length > 0) {
                            return kuser.fullName
                        }
                        return kuser.loginName || kuser.fullName || i18n("Kullanıcı")
                    }
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: fullRoot.primaryText
                }
            }

            MouseArea {
                id: userMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    KCM.KCMLauncher.openSystemSettings("kcm_users")
                    plasmoidRoot.closeLauncher()
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }

        // Power button + popup menu
        Rectangle {
            id: powerBtn
            implicitWidth: 34
            implicitHeight: 34
            radius: width / 2
            antialiasing: true
            color: powerMouse.containsMouse || powerMenu.visible ? fullRoot.itemHoverBg : "transparent"

            Behavior on color { ColorAnimation { duration: 120 } }

            Kirigami.Icon {
                anchors.centerIn: parent
                source: "system-shutdown-symbolic"
                implicitWidth: 18
                implicitHeight: 18
                color: fullRoot.primaryText
            }

            MouseArea {
                id: powerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (powerMenu.visible) {
                        powerMenu.close()
                    } else {
                        powerMenu.popup(powerBtn, 0, -powerMenu.implicitHeight - 6)
                    }
                }
            }

            QQC2.ToolTip.visible: powerMouse.containsMouse && !powerMenu.visible
            QQC2.ToolTip.text: i18n("Güç Seçenekleri")

            QQC2.Menu {
                id: powerMenu

                QQC2.MenuItem {
                    text: i18n("Kilitle")
                    icon.name: "system-lock-screen"
                    visible: sessionManager.canLock
                    onTriggered: {
                        plasmoidRoot.closeLauncher()
                        sessionManager.lock()
                    }
                }

                QQC2.MenuItem {
                    text: i18n("Uyku")
                    icon.name: "system-suspend"
                    visible: sessionManager.canSuspend
                    onTriggered: {
                        plasmoidRoot.closeLauncher()
                        sessionManager.suspend()
                    }
                }

                QQC2.MenuItem {
                    text: i18n("Oturumu Kapat")
                    icon.name: "system-log-out"
                    visible: sessionManager.canLogout
                    onTriggered: {
                        plasmoidRoot.closeLauncher()
                        sessionManager.requestLogout()
                    }
                }

                QQC2.MenuSeparator {}

                QQC2.MenuItem {
                    text: i18n("Yeniden Başlat")
                    icon.name: "system-reboot"
                    visible: sessionManager.canReboot
                    onTriggered: {
                        plasmoidRoot.closeLauncher()
                        sessionManager.requestReboot()
                    }
                }

                QQC2.MenuItem {
                    text: i18n("Kapat")
                    icon.name: "system-shutdown"
                    visible: sessionManager.canShutdown
                    onTriggered: {
                        plasmoidRoot.closeLauncher()
                        sessionManager.requestShutdown()
                    }
                }
            }
        }

        // System Settings gear button
        Rectangle {
            id: settingsBtn
            implicitWidth: 34
            implicitHeight: 34
            radius: width / 2
            antialiasing: true
            color: settingsMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"

            Behavior on color { ColorAnimation { duration: 120 } }

            Kirigami.Icon {
                anchors.centerIn: parent
                source: "settings-configure"
                implicitWidth: 18
                implicitHeight: 18
                color: fullRoot.primaryText
            }

            MouseArea {
                id: settingsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    KCM.KCMLauncher.openSystemSettings("")
                    plasmoidRoot.closeLauncher()
                }
            }

            QQC2.ToolTip.visible: settingsMouse.containsMouse
            QQC2.ToolTip.text: i18n("Sistem Ayarları")
        }
    }
}
