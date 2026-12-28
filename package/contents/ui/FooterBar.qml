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
    bottomLeftRadius: fullRoot.bgStyle === 0 ? 0 : fullRoot.cardRadius
    bottomRightRadius: fullRoot.bgStyle === 0 ? 0 : fullRoot.cardRadius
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

    // İsteğe bağlı yıkıcı güç eylemi onay durumu
    property string pendingActionLabel: ""
    property var pendingActionCallback: null
    readonly property bool hasPendingAction: pendingActionLabel.length > 0

    function clearPendingAction() {
        pendingActionLabel = ""
        pendingActionCallback = null
    }

    function requestDestructiveAction(label, fn) {
        if (Plasmoid.configuration.confirmPowerActions) {
            pendingActionLabel = label
            pendingActionCallback = fn
        } else {
            plasmoidRoot.closeLauncher()
            fn()
        }
    }

    Connections {
        target: plasmoidRoot
        function onPopupOpenChanged() {
            if (!plasmoidRoot.popupOpen) footerRoot.clearPendingAction()
        }
        function onExpandedChanged() {
            if (!plasmoidRoot.expanded) footerRoot.clearPendingAction()
        }
    }

    function openPowerMenu() {
        const items = []

        if (sessionManager.canLock) {
            items.push({
                text: i18n("Ekranı Kilitle"),
                icon: "system-lock-screen",
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.lock()
                }
            })
        }
        if (sessionManager.canSwitchUser) {
            items.push({
                text: i18n("Kullanıcı Değiştir"),
                icon: "system-switch-user",
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.switchUser()
                }
            })
        }
        if (sessionManager.canSuspend) {
            items.push({
                text: i18n("Uyku"),
                icon: "system-suspend",
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.suspend()
                }
            })
        }
        if (sessionManager.canHibernate) {
            items.push({
                text: i18n("Hazırda Beklet"),
                icon: "system-suspend-hibernate",
                callback: function () {
                    plasmoidRoot.closeLauncher()
                    sessionManager.hibernate()
                }
            })
        }
        if (sessionManager.canLogout) {
            items.push({
                text: i18n("Oturumu Kapat"),
                icon: "system-log-out",
                callback: function () {
                    footerRoot.requestDestructiveAction(i18n("Oturum kapatılsın mı?"), function () {
                        sessionManager.requestLogout()
                    })
                }
            })
        }

        if (items.length > 0 && (sessionManager.canReboot || sessionManager.canShutdown)) {
            items.push({ separator: true })
        }

        if (sessionManager.canReboot) {
            items.push({
                text: i18n("Yeniden Başlat"),
                icon: "system-reboot",
                callback: function () {
                    footerRoot.requestDestructiveAction(i18n("Sistem yeniden başlatılsın mı?"), function () {
                        sessionManager.requestReboot()
                    })
                }
            })
        }
        if (sessionManager.canShutdown) {
            items.push({
                text: i18n("Kapat"),
                icon: "system-shutdown",
                callback: function () {
                    footerRoot.requestDestructiveAction(i18n("Bilgisayar kapatılsın mı?"), function () {
                        sessionManager.requestShutdown()
                    })
                }
            })
        }

        if (items.length > 0) {
            fullRoot.showGlassMenu(powerBtn, items, true)
        }
    }

    // Yıkıcı güç eylemi onay şeridi (Kapat / Yeniden Başlat / Oturumu Kapat)
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        spacing: 8
        opacity: footerRoot.pendingActionLabel.length > 0 ? 1.0 : 0.0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }

        Kirigami.Icon {
            source: "dialog-warning"
            implicitWidth: 18
            implicitHeight: 18
        }

        QQC2.Label {
            Layout.fillWidth: true
            text: footerRoot.pendingActionLabel
            font.pixelSize: 13
            font.weight: Font.DemiBold
            color: fullRoot.primaryText
            elide: Text.ElideRight
        }

        Rectangle {
            implicitWidth: confirmLbl.implicitWidth + 20
            implicitHeight: 30
            radius: 10
            antialiasing: true
            color: confirmMouse.containsMouse ? Qt.rgba(0.90, 0.24, 0.24, 0.92) : Qt.rgba(0.90, 0.24, 0.24, 0.78)
            scale: confirmMouse.pressed ? 0.94 : 1.0
            Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }
            Behavior on scale { NumberAnimation { duration: fullRoot.animMicro } }

            QQC2.Label {
                id: confirmLbl
                anchors.centerIn: parent
                text: i18n("Onayla")
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: "#FFFFFF"
            }

            MouseArea {
                id: confirmMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const cb = footerRoot.pendingActionCallback
                    footerRoot.clearPendingAction()
                    plasmoidRoot.closeLauncher()
                    if (typeof cb === "function") cb()
                }
            }
        }

        Rectangle {
            implicitWidth: cancelLbl.implicitWidth + 18
            implicitHeight: 30
            radius: 10
            antialiasing: true
            color: cancelMouse.containsMouse ? fullRoot.pillHoverBg : fullRoot.pillBg
            border.width: 1
            border.color: fullRoot.pillBorder
            scale: cancelMouse.pressed ? 0.94 : 1.0
            Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }
            Behavior on scale { NumberAnimation { duration: fullRoot.animMicro } }

            QQC2.Label {
                id: cancelLbl
                anchors.centerIn: parent
                text: i18n("İptal")
                font.pixelSize: 12
                font.weight: Font.Medium
                color: fullRoot.primaryText
            }

            MouseArea {
                id: cancelMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: footerRoot.clearPendingAction()
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 22
        anchors.rightMargin: 18
        spacing: 10
        opacity: footerRoot.pendingActionLabel.length === 0 ? 1.0 : 0.0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }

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

        // Power button (opens frosted GlassMenu with verified SessionManagement actions)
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

        // System Settings gear button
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
