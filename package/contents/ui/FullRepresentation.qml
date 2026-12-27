import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: fullRoot

    required property PlasmoidItem plasmoidRoot

    readonly property int bgStyle: plasmoidRoot.bgStyle
    readonly property int shadowPad: bgStyle === 0 ? 0 : 12
    readonly property int baseWidth: 468
    readonly property int baseHeight: Plasmoid.configuration.showRecentFiles ? 580 : 440

    Layout.minimumWidth: baseWidth + shadowPad * 2
    Layout.minimumHeight: baseHeight + shadowPad * 2
    Layout.preferredWidth: baseWidth + shadowPad * 2
    Layout.preferredHeight: baseHeight + shadowPad * 2
    Layout.maximumWidth: baseWidth + shadowPad * 2
    Layout.maximumHeight: baseHeight + shadowPad * 2

    implicitWidth: baseWidth + shadowPad * 2
    implicitHeight: baseHeight + shadowPad * 2

    // Navigation state: false = Home (Önerilenler + Son Kullanılanlar), true = Tüm Uygulamalar
    property bool showingAllApps: false
    property string searchQuery: ""

    // Determine whether to render dark or light glass based on config
    readonly property bool isDarkGlass: {
        const mode = Plasmoid.configuration.glassTheme
        if (mode === 1) return true
        if (mode === 2) {
            const bg = Kirigami.Theme.backgroundColor
            return (0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b) < 0.5
        }
        return false
    }

    readonly property real glassAlpha: Math.max(0.45, Math.min(0.96, Plasmoid.configuration.glassOpacity))
    readonly property int cardRadius: bgStyle === 0 ? 12 : Plasmoid.configuration.cornerRadius

    // Glass color palette (kglasscontrol uyumlu yüksek kontrastlı buzlu cam)
    readonly property color surfaceColor: isDarkGlass
        ? Qt.rgba(0.11, 0.13, 0.17, bgStyle === 2 ? Math.max(0.42, glassAlpha - 0.14) : glassAlpha)
        : Qt.rgba(0.95, 0.96, 0.98, bgStyle === 2 ? Math.max(0.52, glassAlpha - 0.12) : glassAlpha)
    readonly property color outerBorderColor: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.15)
        : Qt.rgba(0.0, 0.0, 0.0, 0.14)
    readonly property color innerHighlightColor: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.06)
        : Qt.rgba(1.0, 1.0, 1.0, 0.74)
    readonly property color dividerColor: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.09)
        : Qt.rgba(0.0, 0.0, 0.0, 0.07)
    readonly property color footerColor: isDarkGlass
        ? Qt.rgba(0.07, 0.09, 0.12, 0.42)
        : Qt.rgba(0.86, 0.89, 0.93, 0.46)
    readonly property color primaryText: isDarkGlass ? "#F3F6FA" : "#1C2026"
    readonly property color secondaryText: isDarkGlass ? "#A4AEBC" : "#5C6573"
    readonly property color accentColor: isDarkGlass ? "#60A5FA" : "#2F80ED"
    readonly property color pillBg: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.09)
        : Qt.rgba(1.0, 1.0, 1.0, 0.76)
    readonly property color pillHoverBg: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.17)
        : Qt.rgba(1.0, 1.0, 1.0, 0.96)
    readonly property color pillBorder: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.14)
        : Qt.rgba(0.0, 0.0, 0.0, 0.09)
    readonly property color itemHoverBg: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.12)
        : Qt.rgba(1.0, 1.0, 1.0, 0.68)

    function onOpenStateChanged(isOpen) {
        if (isOpen) {
            searchBar.focusInput()
        } else {
            searchQuery = ""
            searchBar.clearText()
            showingAllApps = false
        }
    }

    // Reset state & focus search bar whenever popup opens/closes
    Connections {
        target: plasmoidRoot
        function onPopupOpenChanged() {
            fullRoot.onOpenStateChanged(plasmoidRoot.popupOpen)
        }
        function onExpandedChanged() {
            if (!plasmoidRoot.useFramelessDialog) {
                fullRoot.onOpenStateChanged(plasmoidRoot.expanded)
            }
        }
    }

    // Escape key closes or resets view; printable characters auto-focus search bar (type-to-search)
    focus: true
    Keys.onEscapePressed: (event) => {
        if (searchQuery.length > 0) {
            searchQuery = ""
            searchBar.clearText()
            event.accepted = true
        } else if (showingAllApps) {
            showingAllApps = false
            event.accepted = true
        } else {
            plasmoidRoot.closeLauncher()
            event.accepted = true
        }
    }
    Keys.onPressed: (event) => {
        if (!searchBar.hasInputFocus
                && event.text.length > 0
                && !/[\x00-\x1F\x7F]/.test(event.text)
                && (event.modifiers === Qt.NoModifier || event.modifiers === Qt.ShiftModifier)) {
            searchBar.appendText(event.text)
            event.accepted = true
        }
    }

    // Çerçevesiz modlarda yumuşak 5 katmanlı dış gölge (iç kısım saydam kalır, camı karartmaz)
    Repeater {
        model: fullRoot.shadowPad > 0 ? 5 : 0
        delegate: Rectangle {
            required property int index
            readonly property real spread: (index + 1) * 2
            x: cardFrame.x - spread
            y: cardFrame.y - spread + Math.min(3, index * 0.7)
            width: cardFrame.width + spread * 2
            height: cardFrame.height + spread * 2
            radius: fullRoot.cardRadius + spread
            antialiasing: true
            color: "transparent"
            border.width: 2.5
            border.color: Qt.rgba(0, 0, 0, (fullRoot.isDarkGlass ? 0.22 : 0.095) * (1 - index / 5.2))
        }
    }

    Item {
        id: cardFrame
        anchors.fill: parent
        anchors.margins: fullRoot.shadowPad

        // Stil 1: Çerçevesiz buzlu saydam kart
        Rectangle {
            anchors.fill: parent
            visible: fullRoot.bgStyle === 1
            radius: fullRoot.cardRadius
            antialiasing: true
            color: fullRoot.surfaceColor
            border.width: 1
            border.color: fullRoot.outerBorderColor

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Math.max(0, parent.radius - 1)
                antialiasing: true
                color: "transparent"
                border.width: 1
                border.color: fullRoot.innerHighlightColor
            }
        }

        // Stil 2: Gerçek duvar kağıdı bulanıklığı + anti-aliased yuvarlatılmış cam kart
        GlassBackground {
            anchors.fill: parent
            visible: fullRoot.bgStyle === 2
            active: (plasmoidRoot.popupOpen || plasmoidRoot.expanded) && fullRoot.bgStyle === 2
            wallpaper: plasmoidRoot.wallpaperPath
            radius: fullRoot.cardRadius
            tintColor: fullRoot.surfaceColor
            outerBorderColor: fullRoot.outerBorderColor
            innerHighlightColor: fullRoot.innerHighlightColor
            blurAmount: Plasmoid.configuration.blurAmount
        }

        // Kart içeriğini köşelerden pürüzsüz (4x MSAA) kırpmak için maske
        Rectangle {
            id: contentMask
            anchors.fill: parent
            radius: fullRoot.cardRadius
            antialiasing: true
            smooth: true
            visible: false
            layer.enabled: true
            layer.smooth: true
            layer.samples: 4
        }

        Item {
            id: cardContent
            anchors.fill: parent
            layer.enabled: fullRoot.bgStyle !== 0
            layer.smooth: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: contentMask
                maskThresholdMin: 0.42
                maskSpreadAtMin: 0.18
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Top body (search + apps + recent files)
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 22
                    Layout.bottomMargin: 14
                    spacing: 16

                    // Top rounded search bar
                    SearchBar {
                        id: searchBar
                        Layout.fillWidth: true
                        fullRoot: fullRoot
                        onQueryEdited: (text) => {
                            fullRoot.searchQuery = text
                        }
                        onEnterPressed: {
                            if (fullRoot.searchQuery.trim().length > 0) {
                                searchResultsView.triggerCurrent()
                            }
                        }
                        onDownPressed: {
                            if (fullRoot.searchQuery.trim().length > 0) {
                                searchResultsView.moveDown()
                            }
                        }
                        onUpPressed: {
                            if (fullRoot.searchQuery.trim().length > 0) {
                                searchResultsView.moveUp()
                            }
                        }
                    }

                    // Dynamic middle content area
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        // 1. Live Search Results View
                        SearchResultsView {
                            id: searchResultsView
                            anchors.fill: parent
                            visible: fullRoot.searchQuery.trim().length > 0
                            fullRoot: fullRoot
                            plasmoidRoot: fullRoot.plasmoidRoot
                        }

                        // 2. Home View: Önerilenler + Son Kullanılanlar
                        ColumnLayout {
                            id: homeView
                            anchors.fill: parent
                            visible: fullRoot.searchQuery.trim().length === 0 && !fullRoot.showingAllApps
                            spacing: 12

                            // Section header: Önerilenler + Tüm Uygulamalar >
                            RowLayout {
                                Layout.fillWidth: true
                                Layout.topMargin: 2

                                QQC2.Label {
                                    text: i18n("Önerilenler")
                                    font.pixelSize: 15
                                    font.weight: Font.DemiBold
                                    color: fullRoot.primaryText
                                    Layout.fillWidth: true
                                }

                                // "Tüm Uygulamalar >" pill button
                                Rectangle {
                                    id: allAppsBtn
                                    implicitWidth: allAppsBtnRow.implicitWidth + 22
                                    implicitHeight: 30
                                    radius: 10
                                    antialiasing: true
                                    color: allAppsMouse.containsMouse ? fullRoot.pillHoverBg : fullRoot.pillBg
                                    border.width: 1
                                    border.color: fullRoot.pillBorder

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    RowLayout {
                                        id: allAppsBtnRow
                                        anchors.centerIn: parent
                                        spacing: 4

                                        QQC2.Label {
                                            text: i18n("Tüm Uygulamalar")
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: fullRoot.primaryText
                                        }

                                        Kirigami.Icon {
                                            source: "arrow-right"
                                            implicitWidth: 12
                                            implicitHeight: 12
                                            color: fullRoot.secondaryText
                                        }
                                    }

                                    MouseArea {
                                        id: allAppsMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: fullRoot.showingAllApps = true
                                    }
                                }
                            }

                            // 4x3 Pinned / Recommended Apps Grid
                            PinnedAppsGrid {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                fullRoot: fullRoot
                                plasmoidRoot: fullRoot.plasmoidRoot
                            }

                            // Recent Files Section ("Son Kullanılanlar")
                            RecentFilesSection {
                                Layout.fillWidth: true
                                visible: Plasmoid.configuration.showRecentFiles
                                fullRoot: fullRoot
                                plasmoidRoot: fullRoot.plasmoidRoot
                            }
                        }

                        // 3. All Applications View
                        AllAppsView {
                            id: allAppsView
                            anchors.fill: parent
                            visible: fullRoot.searchQuery.trim().length === 0 && fullRoot.showingAllApps
                            fullRoot: fullRoot
                            plasmoidRoot: fullRoot.plasmoidRoot
                            onBackRequested: fullRoot.showingAllApps = false
                        }
                    }
                }

                // Bottom Footer Bar (User avatar + name on left; Power & Settings on right)
                FooterBar {
                    Layout.fillWidth: true
                    fullRoot: fullRoot
                    plasmoidRoot: fullRoot.plasmoidRoot
                }
            }
        }
    }
}
