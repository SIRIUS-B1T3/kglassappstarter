import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    switchWidth: Kirigami.Units.gridUnit * 20
    switchHeight: Kirigami.Units.gridUnit * 24

    // Pinned / Favorite applications backed by KActivitiesStats
    readonly property Kicker.KAStatsFavoritesModel favoritesModel: Kicker.KAStatsFavoritesModel {
        id: favModel
        enabled: true
        maxFavorites: Plasmoid.configuration.maxPinnedApps
    }

    // Fallback popular/recent apps if user has no favorites pinned yet
    readonly property Kicker.RecentUsageModel recentAppsModel: Kicker.RecentUsageModel {
        id: recAppsModel
        shownItems: Kicker.RecentUsageModel.OnlyApps
        ordering: Kicker.RecentUsageModel.Popular
        favoritesModel: favModel
    }

    // All installed applications (flat & alphabetically sorted)
    readonly property Kicker.AppsModel allAppsModel: Kicker.AppsModel {
        id: appsModel
        autoPopulate: true
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        appletInterface: root
        favoritesModel: favModel
    }

    // Recently used documents ("Son Kullanılanlar")
    readonly property Kicker.RecentUsageModel recentDocsModel: Kicker.RecentUsageModel {
        id: recDocsModel
        shownItems: Kicker.RecentUsageModel.OnlyDocs
        ordering: Kicker.RecentUsageModel.Recent
    }

    // Live search powered by KRunner (applications, files, calculator, web shortcuts)
    readonly property Kicker.RunnerModel runnerModel: Kicker.RunnerModel {
        id: searchRunnerModel
        appletInterface: root
        favoritesModel: favModel
    }

    // Close the launcher popup cleanly
    function closeLauncher() {
        root.expanded = false
    }

    compactRepresentation: CompactRepresentation {
        plasmoidRoot: root
    }

    fullRepresentation: FullRepresentation {
        plasmoidRoot: root
    }
}
