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
    topLeftRadius: 0
    topRightRadius: 0
    bottomLeftRadius: fullRoot.hasNativePlasmaFrame ? 0 : fullRoot.cardRadius
    bottomRightRadius: fullRoot.hasNativePlasmaFrame ? 0 : fullRoot.cardRadius
    antialiasing: true
    Behavior on color { ColorAnimation { duration: fullRoot.animStd } }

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

    function openPowerMenu() {
        const items = []

        if (sessionManager.canLock) {
            items.push({
                text: i18n("Ekranı Kilitle"),
                icon: "system-lock-screen-symbolic",
                monochrome: true,
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.lock()
                }
            })
        }
        if (sessionManager.canSwitchUser) {
            items.push({
                text: i18n("Kullanıcı Değiştir"),
                icon: "system-switch-user-symbolic",
                monochrome: true,
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.switchUser()
                }
            })
        }
        if (sessionManager.canSuspend) {
            items.push({
                text: i18n("Uyku"),
                icon: "system-suspend-symbolic",
                monochrome: true,
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.suspend()
                }
            })
        }
        if (sessionManager.canHibernate) {
            items.push({
                text: i18n("Hazırda Beklet"),
                icon: "system-suspend-hibernate-symbolic",
                monochrome: true,
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.hibernate()
                }
            })
        }
        if (sessionManager.canLogout) {
            items.push({
                text: i18n("Oturumu Kapat"),
                icon: "system-log-out-symbolic",
                monochrome: true,
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.requestLogout()
                }
            })
        }

        if (items.length > 0 && (sessionManager.canReboot || sessionManager.canShutdown)) {
            items.push({ separator: true })
        }

        if (sessionManager.canReboot) {
            items.push({
                text: i18n("Yeniden Başlat"),
                icon: "system-reboot-symbolic",
                monochrome: true,
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.requestReboot()
                }
            })
        }
        if (sessionManager.canShutdown) {
            items.push({
                text: i18n("Kapat"),
                icon: "system-shutdown-symbolic",
                monochrome: true,
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.requestShutdown()
                }
            })
        }

        if (items.length > 0) {
            fullRoot.showGlassMenu(powerBtn, items, true)
        }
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

            Accessible.role: Accessible.Button
            Accessible.name: i18n("Kullanıcı Hesabı Ayarları")

            scale: userMouse.pressed ? 0.97 : 1.0
            Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
            Behavior on scale { NumberAnimation { duration: fullRoot.animMicro; easing.type: Easing.OutCubic } }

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
                            isMask: true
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

        // Power button (isMask: true -> karanlık ve aydınlık temada her zaman tam kontrast)
        Rectangle {
            id: powerBtn
            implicitWidth: 34
            implicitHeight: 34
            radius: width / 2
            antialiasing: true
            visible: Plasmoid.configuration.showPowerButton
            color: powerMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"

            Accessible.role: Accessible.Button
            Accessible.name: i18n("Güç ve Oturum Seçenekleri")

            scale: powerMouse.pressed ? 0.90 : 1.0
            Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
            Behavior on scale { NumberAnimation { duration: fullRoot.animMicro; easing.type: Easing.OutCubic } }

            Kirigami.Icon {
                anchors.centerIn: parent
                source: "system-shutdown-symbolic"
                implicitWidth: 18
                implicitHeight: 18
                isMask: true
                color: fullRoot.primaryText
            }

            MouseArea {
                id: powerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: footerRoot.openPowerMenu()
            }

            QQC2.ToolTip.visible: powerMouse.containsMouse && !fullRoot.hasOpenMenu
            QQC2.ToolTip.text: i18n("Güç ve Oturum Seçenekleri")
        }

        // System Settings gear button (isMask: true -> karanlık ve aydınlık temada tam kontrast)
        Rectangle {
            id: settingsBtn
            implicitWidth: 34
            implicitHeight: 34
            radius: width / 2
            antialiasing: true
            visible: Plasmoid.configuration.showSettingsButton
            color: settingsMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"

            Accessible.role: Accessible.Button
            Accessible.name: i18n("Sistem Ayarları")

            scale: settingsMouse.pressed ? 0.90 : 1.0
            Behavior on color { ColorAnimation { duration: fullRoot.animFast } }
            Behavior on scale { NumberAnimation { duration: fullRoot.animMicro; easing.type: Easing.OutCubic } }

            Kirigami.Icon {
                anchors.centerIn: parent
                source: "settings-configure"
                implicitWidth: 18
                implicitHeight: 18
                isMask: true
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

            QQC2.ToolTip.visible: settingsMouse.containsMouse && !fullRoot.hasOpenMenu
            QQC2.ToolTip.text: i18n("Sistem Ayarları")
        }
    }
}
