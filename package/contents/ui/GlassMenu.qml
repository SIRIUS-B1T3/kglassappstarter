import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Saf Item katmanı tabanlı buzlu cam menü: QQC2.Popup koordinat sıfırlama hatasından bağımsız,
// mapToGlobal farkı ile anchorItem'ın tam üstünde/altında ve pencere sınırları içinde açılır.
Item {
    id: menuLayer

    required property Item fullRoot

    property var menuItems: []
    property int highlightedIndex: -1
    property bool isOpen: false
    property int openOrigin: Item.TopLeft

    anchors.fill: parent
    visible: isOpen || menuBox.opacity > 0.01
    enabled: isOpen
    z: 70

    readonly property int menuPadding: 6

    readonly property int computedHeight: {
        let h = menuPadding * 2
        for (let i = 0; i < menuItems.length; i++) {
            const it = menuItems[i]
            h += (it && it.separator) ? 9 : 34
            if (i > 0) h += 2
        }
        return Math.min(Math.max(120, height - 24), Math.min(340, Math.max(46, h)))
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

    function openMenu(anchorItem, itemsList, preferAbove) {
        menuItems = itemsList || []
        if (menuItems.length === 0 || !anchorItem) return

        const targetW = computedWidth
        const targetH = computedHeight
        const edgePad = 10

        // layer.enabled (MultiEffect) sınırlarından etkilenmeyen kesin koordinat hesabı
        const anchorGlobal = anchorItem.mapToGlobal(0, 0)
        const layerGlobal = menuLayer.mapToGlobal(0, 0)
        const relX = anchorGlobal.x - layerGlobal.x
        const relY = anchorGlobal.y - layerGlobal.y

        // Yatay konum: buton sağ yarıdaysa sağ kenarını butona hizala
        let posX = relX
        if (relX + anchorItem.width / 2 > menuLayer.width / 2) {
            posX = relX + anchorItem.width - targetW
        }
        posX = Math.max(edgePad, Math.min(menuLayer.width - targetW - edgePad, posX))

        // Dikey konum: preferAbove ise butonun hemen üstünde, değilse hemen altında
        let posY = preferAbove
                   ? (relY - targetH - 6)
                   : (relY + anchorItem.height + 4)

        if (preferAbove && posY < edgePad) {
            posY = relY + anchorItem.height + 4
        } else if (!preferAbove && posY + targetH > menuLayer.height - edgePad) {
            posY = relY - targetH - 6
        }
        posY = Math.max(edgePad, Math.min(menuLayer.height - targetH - edgePad, posY))

        // Açıldığı köşeye göre doğal transformOrigin seçimi
        const alignRight = (relX + anchorItem.width / 2 > menuLayer.width / 2)
        const openedAbove = (posY + targetH <= relY + 4)
        openOrigin = openedAbove
                     ? (alignRight ? Item.BottomRight : Item.BottomLeft)
                     : (alignRight ? Item.TopRight : Item.TopLeft)

        menuBox.x = Math.round(posX)
        menuBox.y = Math.round(posY)
        highlightedIndex = -1
        isOpen = true
        menuBox.forceActiveFocus()
    }

    function close() {
        isOpen = false
        highlightedIndex = -1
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

    function triggerHighlighted() {
        if (highlightedIndex >= 0 && highlightedIndex < menuItems.length) {
            const it = menuItems[highlightedIndex]
            if (it && !it.separator && it.enabled !== false && typeof it.callback === "function") {
                close()
                it.callback()
            }
        }
    }

    // Dışarı tıklayınca menüyü kapat
    MouseArea {
        anchors.fill: parent
        onClicked: menuLayer.close()
    }

    Item {
        id: menuBox
        width: menuLayer.computedWidth
        height: menuLayer.computedHeight
        transformOrigin: menuLayer.openOrigin
        scale: menuLayer.isOpen ? 1.0 : 0.92
        opacity: menuLayer.isOpen ? 1.0 : 0.0

        Behavior on scale { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }

        Keys.onDownPressed: (event) => { menuLayer.moveHighlight(1); event.accepted = true }
        Keys.onUpPressed: (event) => { menuLayer.moveHighlight(-1); event.accepted = true }
        Keys.onReturnPressed: (event) => { menuLayer.triggerHighlighted(); event.accepted = true }
        Keys.onEnterPressed: (event) => { menuLayer.triggerHighlighted(); event.accepted = true }
        Keys.onEscapePressed: (event) => { menuLayer.close(); event.accepted = true }

        // Yumuşak dış gölge
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: 17
            antialiasing: true
            color: "transparent"
            border.width: 3
            border.color: Qt.rgba(0, 0, 0, fullRoot.isDarkGlass ? 0.34 : 0.14)
        }

        // Buzlu cam menü yüzeyi
        Rectangle {
            anchors.fill: parent
            radius: 14
            antialiasing: true
            color: fullRoot.isDarkGlass
                   ? Qt.rgba(0.13, 0.15, 0.20, 0.96)
                   : Qt.rgba(0.96, 0.97, 0.99, 0.97)
            border.width: 1
            border.color: fullRoot.outerBorderColor

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: 13
                antialiasing: true
                color: "transparent"
                border.width: 1
                border.color: fullRoot.innerHighlightColor
            }

            // Menü içi tıklamanın dış alana sızmasını engelle
            MouseArea {
                anchors.fill: parent
            }

            Flickable {
                anchors.fill: parent
                anchors.margins: menuLayer.menuPadding
                clip: true
                contentWidth: width
                contentHeight: contentCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: contentCol
                    width: parent.width
                    spacing: 2

                    Repeater {
                        model: menuLayer.menuItems

                        delegate: Item {
                            id: rowContainer
                            required property int index
                            required property var modelData

                            readonly property bool isSep: !!modelData.separator
                            readonly property bool isEnabled: modelData.enabled !== false

                            Layout.fillWidth: true
                            implicitHeight: isSep ? 9 : 34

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

                            Rectangle {
                                visible: !rowContainer.isSep
                                anchors.fill: parent
                                radius: 9
                                antialiasing: true
                                opacity: rowContainer.isEnabled ? 1.0 : 0.45
                                color: (rowMouse.containsMouse || menuLayer.highlightedIndex === rowContainer.index) && rowContainer.isEnabled
                                       ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.24 : 0.15)
                                       : "transparent"

                                Accessible.role: Accessible.MenuItem
                                Accessible.name: rowContainer.modelData.text || ""

                                Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 10

                                    Kirigami.Icon {
                                        implicitWidth: 16
                                        implicitHeight: 16
                                        source: rowContainer.modelData.icon || ""
                                        visible: (rowContainer.modelData.icon || "").length > 0
                                        isMask: !!rowContainer.modelData.monochrome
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
                                    onEntered: menuLayer.highlightedIndex = rowContainer.index
                                    onClicked: {
                                        const cb = rowContainer.modelData.callback
                                        menuLayer.close()
                                        if (typeof cb === "function") cb()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
