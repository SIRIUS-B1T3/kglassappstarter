import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.milou as Milou

ColumnLayout {
    id: searchViewRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    readonly property string trimmedQuery: fullRoot.searchQuery.trim()
    property bool webRowSelected: false

    readonly property var searchEngines: [
        { name: "Google", url: "https://www.google.com/search?q=" },
        { name: "DuckDuckGo", url: "https://duckduckgo.com/?q=" },
        { name: "Brave Search", url: "https://search.brave.com/search?q=" },
        { name: "Bing", url: "https://www.bing.com/search?q=" },
        { name: "Yandex", url: "https://yandex.com.tr/search/?text=" }
    ]

    readonly property var currentEngine: {
        const idx = Plasmoid.configuration.webSearchEngine
        if (idx >= 0 && idx < searchEngines.length) {
            return searchEngines[idx]
        }
        return searchEngines[0]
    }

    spacing: 8

    function openWebSearch() {
        if (trimmedQuery.length === 0) return
        Qt.openUrlExternally(currentEngine.url + encodeURIComponent(trimmedQuery))
        plasmoidRoot.closeLauncher()
    }

    function triggerCurrent() {
        if (webRowSelected || resultsList.count === 0) {
            openWebSearch()
            return
        }
        const idx = Math.max(0, Math.min(resultsList.currentIndex, resultsList.count - 1))
        milouModel.run(milouModel.index(idx, 0))
        plasmoidRoot.closeLauncher()
    }

    function moveDown() {
        if (resultsList.count === 0) {
            webRowSelected = true
            return
        }
        if (webRowSelected) {
            webRowSelected = false
            resultsList.currentIndex = 0
        } else if (resultsList.currentIndex + 1 < resultsList.count) {
            resultsList.currentIndex += 1
        } else {
            webRowSelected = true
        }
    }

    function moveUp() {
        if (resultsList.count === 0) {
            webRowSelected = true
            return
        }
        if (webRowSelected) {
            webRowSelected = false
            resultsList.currentIndex = resultsList.count - 1
        } else if (resultsList.currentIndex > 0) {
            resultsList.currentIndex -= 1
        } else {
            webRowSelected = true
        }
    }

    Milou.ResultsModel {
        id: milouModel
        queryString: searchViewRoot.trimmedQuery
        limit: 20

        onQueryStringChanged: {
            searchViewRoot.webRowSelected = false
            resultsList.currentIndex = 0
        }
        onModelReset: {
            resultsList.currentIndex = 0
        }
        onRowsInserted: {
            if (resultsList.currentIndex < 0 && resultsList.count > 0) {
                resultsList.currentIndex = 0
            }
        }
    }

    // KDE Plasma / KRunner sonuç listesi (uygulamalar, dosyalar, ayarlar, hesap makinesi vb.)
    ListView {
        id: resultsList
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: 0
        highlightMoveDuration: 80

        model: milouModel

        QQC2.ScrollBar.vertical: QQC2.ScrollBar {
            policy: QQC2.ScrollBar.AsNeeded
        }

        section.property: "category"
        section.criteria: ViewSection.FullString
        section.delegate: Item {
            required property string section
            width: resultsList.width
            height: 26

            QQC2.Label {
                anchors.left: parent.left
                anchors.leftMargin: 6
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 4
                text: parent.section
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: fullRoot.secondaryText
            }
        }

        delegate: Rectangle {
            id: resultRow
            width: resultsList.width
            height: 46
            radius: 12
            antialiasing: true

            required property int index
            required property var model

            readonly property bool isSelected: !searchViewRoot.webRowSelected && resultsList.currentIndex === index

            color: isSelected
                   ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.22 : 0.14)
                   : (rowMouse.containsMouse ? fullRoot.itemHoverBg : "transparent")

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
                        text: resultRow.model.subtext || ""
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
                onEntered: {
                    searchViewRoot.webRowSelected = false
                    resultsList.currentIndex = resultRow.index
                }
                onClicked: {
                    milouModel.run(milouModel.index(resultRow.index, 0))
                    plasmoidRoot.closeLauncher()
                }
            }
        }

        // Yerel eşleşme yokken bilgi mesajı
        ColumnLayout {
            anchors.centerIn: parent
            visible: resultsList.count === 0 && !milouModel.querying
            spacing: 6

            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                source: "edit-find"
                implicitWidth: 32
                implicitHeight: 32
                color: fullRoot.secondaryText
                opacity: 0.65
            }

            QQC2.Label {
                Layout.alignment: Qt.AlignHCenter
                text: i18n("Yerel uygulama veya dosya bulunamadı")
                font.pixelSize: 13
                font.weight: Font.Medium
                color: fullRoot.secondaryText
            }
        }
    }

    // Ayırıcı çizgi
    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: fullRoot.dividerColor
        visible: searchViewRoot.trimmedQuery.length > 0
    }

    // Her zaman erişilebilir "Web'de ara" satırı
    Rectangle {
        id: webSearchRow
        Layout.fillWidth: true
        implicitHeight: 46
        radius: 12
        antialiasing: true
        visible: searchViewRoot.trimmedQuery.length > 0

        readonly property bool isHighlighted: searchViewRoot.webRowSelected || resultsList.count === 0

        color: isHighlighted
               ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.22 : 0.14)
               : (webMouse.containsMouse ? fullRoot.itemHoverBg : fullRoot.pillBg)
        border.width: 1
        border.color: isHighlighted
                      ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.35)
                      : fullRoot.pillBorder

        Behavior on color { ColorAnimation { duration: 100 } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 12

            Kirigami.Icon {
                implicitWidth: 24
                implicitHeight: 24
                source: "internet-web-browser"
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                QQC2.Label {
                    Layout.fillWidth: true
                    text: i18n("Web'de ara: \"%1\"", searchViewRoot.trimmedQuery)
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    color: fullRoot.primaryText
                    elide: Text.ElideRight
                }

                QQC2.Label {
                    Layout.fillWidth: true
                    text: i18n("%1 ile tarayıcıda aç", searchViewRoot.currentEngine.name)
                    font.pixelSize: 11
                    color: fullRoot.secondaryText
                    elide: Text.ElideRight
                }
            }

            Kirigami.Icon {
                source: "arrow-right"
                implicitWidth: 14
                implicitHeight: 14
                color: fullRoot.secondaryText
            }
        }

        MouseArea {
            id: webMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: searchViewRoot.webRowSelected = true
            onClicked: searchViewRoot.openWebSearch()
        }
    }
}
