import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

Item {
    id: fullRoot

    required property PlasmoidItem plasmoidRoot

    Layout.minimumWidth: 420
    Layout.minimumHeight: 500
    Layout.preferredWidth: 468
    Layout.preferredHeight: Plasmoid.configuration.showRecentFiles ? 580 : 440
    Layout.maximumWidth: 560
    Layout.maximumHeight: 700

    implicitWidth: Layout.preferredWidth
    implicitHeight: Layout.preferredHeight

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

    readonly property real glassAlpha: Math.max(0.45, Math.min(0.98, Plasmoid.configuration.glassOpacity))
    readonly property int cardRadius: Plasmoid.configuration.cornerRadius

    // Glass color palette
    readonly property color surfaceColor: isDarkGlass
        ? Qt.rgba(0.11, 0.13, 0.17, glassAlpha)
        : Qt.rgba(0.95, 0.96, 0.98, glassAlpha)
    readonly property color surfaceTopSheen: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.06)
        : Qt.rgba(1.0, 1.0, 1.0, 0.45)
    readonly property color borderColor: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.15)
        : Qt.rgba(1.0, 1.0, 1.0, 0.78)
    readonly property color dividerColor: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.08)
        : Qt.rgba(0.0, 0.0, 0.0, 0.07)
    readonly property color footerColor: isDarkGlass
        ? Qt.rgba(0.08, 0.09, 0.13, Math.min(0.95, glassAlpha + 0.08))
        : Qt.rgba(0.89, 0.91, 0.94, Math.min(0.94, glassAlpha + 0.06))
    readonly property color primaryText: isDarkGlass ? "#F3F6FA" : "#1C2026"
    readonly property color secondaryText: isDarkGlass ? "#A4AEBC" : "#5C6573"
    readonly property color accentColor: isDarkGlass ? "#60A5FA" : "#2F80ED"
    readonly property color pillBg: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.09)
        : Qt.rgba(1.0, 1.0, 1.0, 0.75)
    readonly property color pillHoverBg: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.16)
        : Qt.rgba(1.0, 1.0, 1.0, 0.96)
    readonly property color pillBorder: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.14)
        : Qt.rgba(0.0, 0.0, 0.0, 0.09)
    readonly property color itemHoverBg: isDarkGlass
        ? Qt.rgba(1.0, 1.0, 1.0, 0.11)
        : Qt.rgba(1.0, 1.0, 1.0, 0.68)

    // Sync search text to KRunner model
    onSearchQueryChanged: {
        plasmoidRoot.runnerModel.query = searchQuery
    }

    // Reset state & focus search bar whenever popup opens/closes
    Connections {
        target: plasmoidRoot
        function onExpandedChanged() {
            if (plasmoidRoot.expanded) {
                searchBar.focusInput()
            } else {
                searchQuery = ""
                searchBar.clearText()
                showingAllApps = false
            }
        }
    }

    // Escape key closes or resets view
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

    // Main frosted glass card
    Rectangle {
        id: glassCard
        anchors.fill: parent
        radius: fullRoot.cardRadius
        color: fullRoot.surfaceColor
        border.width: 1
        border.color: fullRoot.borderColor
        clip: true

        // Subtle frosted glass top gradient sheen
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: fullRoot.surfaceTopSheen }
                GradientStop { position: 0.45; color: "transparent" }
                GradientStop { position: 1.0; color: "transparent" }
            }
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
                        if (fullRoot.searchQuery.length > 0) {
                            searchResultsView.triggerFirstResult()
                        }
                    }
                    onDownPressed: {
                        if (fullRoot.searchQuery.length > 0) {
                            searchResultsView.focusList()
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
                        visible: fullRoot.searchQuery.length > 0
                        fullRoot: fullRoot
                        plasmoidRoot: fullRoot.plasmoidRoot
                    }

                    // 2. Home View: Önerilenler + Son Kullanılanlar
                    ColumnLayout {
                        id: homeView
                        anchors.fill: parent
                        visible: fullRoot.searchQuery.length === 0 && !fullRoot.showingAllApps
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
                        visible: fullRoot.searchQuery.length === 0 && fullRoot.showingAllApps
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
