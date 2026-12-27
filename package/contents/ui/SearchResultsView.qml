import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: searchViewRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    function triggerFirstResult() {
        const rm = plasmoidRoot.runnerModel
        for (let i = 0; i < rm.count; i++) {
            const subModel = rm.modelForRow(i)
            if (subModel && subModel.count > 0) {
                subModel.trigger(0, "", null)
                plasmoidRoot.closeLauncher()
                return
            }
        }
    }

    function focusList() {
        resultsFlickable.forceActiveFocus()
    }

    // Empty state when no KRunner matches are found
    ColumnLayout {
        anchors.centerIn: parent
        visible: plasmoidRoot.runnerModel.count === 0
        spacing: 8

        Kirigami.Icon {
            Layout.alignment: Qt.AlignHCenter
            source: "edit-find"
            implicitWidth: 36
            implicitHeight: 36
            color: fullRoot.secondaryText
            opacity: 0.65
        }

        QQC2.Label {
            Layout.alignment: Qt.AlignHCenter
            text: i18n("Sonuç bulunamadı")
            font.pixelSize: 13.5
            font.weight: Font.Medium
            color: fullRoot.secondaryText
        }
    }

    Flickable {
        id: resultsFlickable
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: resultsColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        QQC2.ScrollBar.vertical: QQC2.ScrollBar {
            policy: QQC2.ScrollBar.AsNeeded
        }

        ColumnLayout {
            id: resultsColumn
            width: resultsFlickable.width
            spacing: 10

            Repeater {
                model: plasmoidRoot.runnerModel.count

                delegate: ColumnLayout {
                    id: categorySection
                    Layout.fillWidth: true
                    spacing: 4

                    required property int index
                    readonly property var subModel: plasmoidRoot.runnerModel.modelForRow(index)

                    visible: subModel && subModel.count > 0

                    QQC2.Label {
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        Layout.topMargin: categorySection.index === 0 ? 0 : 4
                        text: categorySection.subModel ? (categorySection.subModel.description || "") : ""
                        visible: text.length > 0
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: fullRoot.secondaryText
                    }

                    Repeater {
                        model: categorySection.subModel

                        delegate: Rectangle {
                            id: resultRow
                            Layout.fillWidth: true
                            implicitHeight: 46
                            radius: 12
                            color: rowMouse.containsMouse ? fullRoot.itemHoverBg : "transparent"

                            required property int index
                            required property var model

                            Behavior on color { ColorAnimation { duration: 100 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 12

                                Kirigami.Icon {
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    source: resultRow.model.decoration || "application-x-executable"
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: resultRow.model.display || ""
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: fullRoot.primaryText
                                        elide: Text.ElideRight
                                    }

                                    QQC2.Label {
                                        Layout.fillWidth: true
                                        text: resultRow.model.description || ""
                                        visible: text.length > 0
                                        font.pixelSize: 11
                                        color: fullRoot.secondaryText
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (categorySection.subModel) {
                                        categorySection.subModel.trigger(resultRow.index, "", null)
                                        plasmoidRoot.closeLauncher()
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
