import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: searchBarRoot

    required property Item fullRoot

    signal queryEdited(string text)
    signal enterPressed()
    signal downPressed()
    signal upPressed()

    implicitHeight: 42

    readonly property bool hasInputFocus: searchField.activeFocus

    function focusInput() {
        searchField.forceActiveFocus()
    }

    function clearText() {
        searchField.text = ""
    }

    function appendText(str) {
        if (!str || str.length === 0) return
        searchField.text += str
        searchField.cursorPosition = searchField.text.length
        searchField.forceActiveFocus()
    }

    Rectangle {
        id: pillContainer
        anchors.fill: parent
        radius: height / 2
        color: fullRoot.isDarkGlass
               ? Qt.rgba(1.0, 1.0, 1.0, searchField.activeFocus ? 0.14 : 0.09)
               : Qt.rgba(1.0, 1.0, 1.0, searchField.activeFocus ? 0.96 : 0.86)
        border.width: 1
        border.color: searchField.activeFocus
                      ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.45)
                      : fullRoot.pillBorder
        clip: true

        Behavior on color { ColorAnimation { duration: fullRoot.animStd } }
        Behavior on border.color { ColorAnimation { duration: fullRoot.animStd } }

        // Subtle bottom blue accent line when focused (matching the design)
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: searchField.activeFocus ? 14 : 26
            anchors.rightMargin: searchField.activeFocus ? 14 : 26
            height: 2
            radius: 1
            color: fullRoot.accentColor
            opacity: searchField.activeFocus ? 0.9 : 0.30

            Behavior on anchors.leftMargin { NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic } }
            Behavior on anchors.rightMargin { NumberAnimation { duration: fullRoot.animStd; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: fullRoot.animStd } }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 15
            anchors.rightMargin: 12
            spacing: 10

            Kirigami.Icon {
                source: "search"
                implicitWidth: 18
                implicitHeight: 18
                color: fullRoot.secondaryText
            }

            QQC2.TextField {
                id: searchField
                Layout.fillWidth: true
                Layout.fillHeight: true
                verticalAlignment: TextInput.AlignVCenter
                placeholderText: Plasmoid.configuration.searchPlaceholder || i18n("Uygulamalarda veya web'de ara...")
                placeholderTextColor: fullRoot.secondaryText
                color: fullRoot.primaryText
                font.pixelSize: 14
                background: Item {}
                leftPadding: 0
                rightPadding: 0
                selectByMouse: true

                onTextChanged: searchBarRoot.queryEdited(text)
                Keys.onReturnPressed: searchBarRoot.enterPressed()
                Keys.onEnterPressed: searchBarRoot.enterPressed()
                Keys.onDownPressed: searchBarRoot.downPressed()
                Keys.onUpPressed: searchBarRoot.upPressed()
            }

            // Clear button when query is non-empty (scale + opacity giriş/çıkış animasyonu)
            Item {
                implicitWidth: 24
                implicitHeight: 24
                opacity: searchField.text.length > 0 ? 1.0 : 0.0
                scale: searchField.text.length > 0 ? (clearMouse.pressed ? 0.88 : 1.0) : 0.72
                visible: opacity > 0.01
                enabled: searchField.text.length > 0

                Behavior on opacity { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: clearMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"
                    Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }
                }

                Kirigami.Icon {
                    anchors.centerIn: parent
                    source: "edit-clear"
                    implicitWidth: 14
                    implicitHeight: 14
                    color: fullRoot.secondaryText
                }

                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        searchField.text = ""
                        searchField.forceActiveFocus()
                    }
                }
            }
        }
    }
}
