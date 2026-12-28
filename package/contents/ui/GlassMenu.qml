import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Buzlu cam temasıyla tam uyumlu bağlam ve güç menüsü (deterministik koordinat & sınır korumalı)
QQC2.Popup {
    id: menuPopup

    required property Item fullRoot

    // Öğe formatı: { text: string, icon: string, separator?: bool, enabled?: bool, callback?: function }
    property var menuItems: []
    property int highlightedIndex: -1

    padding: 6
    margins: 0
    closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside
    modal: false
    focus: true

    readonly property int computedHeight: {
        let h = padding * 2
        for (let i = 0; i < menuItems.length; i++) {
            const it = menuItems[i]
            h += (it && it.separator) ? 9 : 34
            if (i > 0) h += 2
        }
        return Math.min(340, Math.max(46, h))
    }

    readonly property int computedWidth: {
        let maxChars = 16
        for (let i = 0; i < menuItems.length; i++) {
            const it = menuItems[i]
            if (it && !it.separator && it.text) {
                maxChars = Math.max(maxChars, String(it.text).length)
            }
        }
        return Math.max(204, Math.min(280, maxChars * 8 + 64))
    }

    width: computedWidth
    height: computedHeight

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 110; easing.type: Easing.OutCubic }
        NumberAnimation { property: "scale"; from: 0.96; to: 1.0; duration: 110; easing.type: Easing.OutCubic }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 90 }
    }

    onOpened: {
        highlightedIndex = -1
        forceActiveFocus()
    }

    function openMenu(anchorItem, itemsList, preferAbove) {
        menuItems = itemsList || []
        if (menuItems.length === 0 || !anchorItem) return

        const overlay = fullRoot.menuOverlay || fullRoot
        parent = overlay

        // Deterministik genişlik ve yükseklik hesabı (layout gecikmesine bağlı ortada açılma hatasını önler)
        const targetW = computedWidth
        const targetH = computedHeight
        const edgePad = 10

        const pt = anchorItem.mapToItem(overlay, 0, 0)

        // Yatay konum: buton sağ tarafa yakınsa sağ kenarını butona hizala
        let posX = pt.x
        if (pt.x + anchorItem.width / 2 > overlay.width / 2) {
            posX = pt.x + anchorItem.width - targetW
        }
        posX = Math.max(edgePad, Math.min(overlay.width - targetW - edgePad, posX))

        // Dikey konum: preferAbove ise butonun tam üstüne, değilse tam altına yerleştir; taşarsa ters yöne al
        let posY = preferAbove
                   ? (pt.y - targetH - 6)
                   : (pt.y + anchorItem.height + 4)

        if (preferAbove && posY < edgePad) {
            posY = pt.y + anchorItem.height + 4
        } else if (!preferAbove && posY + targetH > overlay.height - edgePad) {
            posY = pt.y - targetH - 6
        }
        posY = Math.max(edgePad, Math.min(overlay.height - targetH - edgePad, posY))

        x = Math.round(posX)
        y = Math.round(posY)
        open()
    }

    function moveHighlight(step) {
        const len = menuItems.length
        if (len === 0) return
        let idx = highlightedIndex
        for (let tries = 0; tries < len; tries++) {
            idx = (idx + step + len) % len
            const it = menuItems[idx]
            if (it && !it.separator && it.enabled !== false) {
                highlightedIndex = idx
                return
            }
        }
    }

    Keys.onDownPressed: (event) => { moveHighlight(1); event.accepted = true }
    Keys.onUpPressed: (event) => { moveHighlight(-1); event.accepted = true }
    Keys.onReturnPressed: (event) => { triggerHighlighted(); event.accepted = true }
    Keys.onEnterPressed: (event) => { triggerHighlighted(); event.accepted = true }

    function triggerHighlighted() {
        if (highlightedIndex >= 0 && highlightedIndex < menuItems.length) {
            const it = menuItems[highlightedIndex]
            if (it && !it.separator && it.enabled !== false && typeof it.callback === "function") {
                close()
                it.callback()
            }
        }
    }

    background: Item {
        // Yumuşak dış gölge
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: 17
            antialiasing: true
            color: "transparent"
            border.width: 3
            border.color: Qt.rgba(0, 0, 0, fullRoot.isDarkGlass ? 0.30 : 0.12)
        }

        // Buzlu cam menü yüzeyi
        Rectangle {
            anchors.fill: parent
            radius: 14
            antialiasing: true
            color: fullRoot.isDarkGlass
                   ? Qt.rgba(0.13, 0.15, 0.20, 0.95)
                   : Qt.rgba(0.96, 0.97, 0.99, 0.96)
            border.width: 1
            border.color: fullRoot.outerBorderColor

            // İnce iç cam parıltısı
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: 13
                antialiasing: true
                color: "transparent"
                border.width: 1
                border.color: fullRoot.innerHighlightColor
            }
        }
    }

    contentItem: Flickable {
        clip: true
        contentWidth: width
        contentHeight: contentCol.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: contentCol
            width: parent.width
            spacing: 2

            Repeater {
                model: menuPopup.menuItems

                delegate: Item {
                    id: rowContainer
                    required property int index
                    required property var modelData

                    readonly property bool isSep: !!modelData.separator
                    readonly property bool isEnabled: modelData.enabled !== false

                    Layout.fillWidth: true
                    implicitHeight: isSep ? 9 : 34

                    // Ayırıcı çizgi
                    Rectangle {
                        visible: rowContainer.isSep
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        height: 1
                        color: fullRoot.dividerColor
                    }

                    // Menü öğesi
                    Rectangle {
                        visible: !rowContainer.isSep
                        anchors.fill: parent
                        radius: 9
                        antialiasing: true
                        opacity: rowContainer.isEnabled ? 1.0 : 0.45
                        color: (rowMouse.containsMouse || menuPopup.highlightedIndex === rowContainer.index) && rowContainer.isEnabled
                               ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.24 : 0.15)
                               : "transparent"

                        Accessible.role: Accessible.MenuItem
                        Accessible.name: rowContainer.modelData.text || ""

                        Behavior on color { ColorAnimation { duration: 90 } }

                        RowLayout {
                            id: itemRow
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            Kirigami.Icon {
                                implicitWidth: 16
                                implicitHeight: 16
                                source: rowContainer.modelData.icon || ""
                                visible: (rowContainer.modelData.icon || "").length > 0
                                color: fullRoot.primaryText
                            }

                            QQC2.Label {
                                Layout.fillWidth: true
                                text: rowContainer.modelData.text || ""
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: fullRoot.primaryText
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: rowContainer.isEnabled
                            cursorShape: Qt.PointingHandCursor
                            onEntered: menuPopup.highlightedIndex = rowContainer.index
                            onClicked: {
                                const cb = rowContainer.modelData.callback
                                menuPopup.close()
                                if (typeof cb === "function") cb()
                            }
                        }
                    }
                }
            }
        }
    }
}
