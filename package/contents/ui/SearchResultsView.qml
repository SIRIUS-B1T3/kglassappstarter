import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQml
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.milou as Milou

ColumnLayout {
    id: searchViewRoot

    required property Item fullRoot
    required property PlasmoidItem plasmoidRoot

    readonly property string trimmedQuery: fullRoot.searchQuery.trim()
    property bool webRowSelected: false
    property string errorBannerText: ""
    property string toastText: ""

    Timer {
        id: toastTimer
        interval: 1600
        repeat: false
        onTriggered: searchViewRoot.toastText = ""
    }

    function copyResultText(text) {
        if (!text) return
        plasmoidRoot.copyToClipboard(text)
        toastText = i18n("Panoya kopyalandı: %1", text)
        toastTimer.restart()
    }

    readonly property var searchEngines: [
        { name: "Google", url: "https://www.google.com/search?q=" },
        { name: "DuckDuckGo", url: "https://duckduckgo.com/?q=" },
        { name: "Brave Search", url: "https://search.brave.com/search?q=" },
        { name: "Bing", url: "https://www.bing.com/search?q=" },
        { name: "Yandex", url: "https://yandex.com.tr/search/?text=" }
    ]

    readonly property var currentEngine: {
        const idx = Plasmoid.configuration.webSearchEngine
        if (idx === 5) {
            const tpl = (Plasmoid.configuration.customSearchUrl || "").trim()
            if (tpl.length > 0 && (tpl.startsWith("https://") || tpl.startsWith("http://"))) {
                return { name: i18n("Özel Arama"), url: tpl }
            }
        }
        if (idx >= 0 && idx < searchEngines.length) {
            return searchEngines[idx]
        }
        return searchEngines[0]
    }

    spacing: 8

    // Türkçe büyük/küçük harf uyumlu normalizasyon (İ->i, I->ı)
    function normalizeTr(text) {
        if (!text) return ""
        return String(text)
            .replace(/İ/g, "i")
            .replace(/I/g, "ı")
            .toLocaleLowerCase("tr-TR")
            .trim()
    }

    // Türkçe diakritik duyarsız yedek normalizasyon (tarayici -> tarayıcı eşleşmesi için)
    function normalizeAscii(text) {
        return normalizeTr(text)
            .replace(/ı/g, "i")
            .replace(/ğ/g, "g")
            .replace(/ü/g, "u")
            .replace(/ş/g, "s")
            .replace(/ö/g, "o")
            .replace(/ç/g, "c")
    }

    // Baş harf kısaltması çıkarıcı ("Visual Studio Code" -> "vsc", "Sistem Ayarları" -> "sa")
    function extractAcronym(normText) {
        if (!normText) return ""
        const parts = normText.split(/[\s\-_./]+/)
        let out = ""
        for (let i = 0; i < parts.length; i++) {
            if (parts[i].length > 0) out += parts[i].charAt(0)
        }
        return out
    }

    // Sıralı bulanık (fuzzy subsequence) eşleşme ("ff" -> "firefox", "vsc" -> "vscode")
    function isFuzzyMatch(query, target) {
        if (!query || !target || query.length < 2 || query.length > target.length) return false
        let qi = 0
        for (let ti = 0; ti < target.length && qi < query.length; ti++) {
            if (target.charAt(ti) === query.charAt(qi)) {
                qi += 1
            }
        }
        return qi === query.length
    }

    function buildSearchUrl(query) {
        const encoded = encodeURIComponent(query)
        const base = currentEngine.url
        if (base.indexOf("%s") !== -1) {
            return base.replace(/%s/g, encoded)
        }
        return base + encoded
    }

    function openWebSearch() {
        if (trimmedQuery.length === 0) return
        errorBannerText = ""
        const ok = Qt.openUrlExternally(buildSearchUrl(trimmedQuery))
        if (ok) {
            plasmoidRoot.closeLauncher()
        } else {
            errorBannerText = i18n("Varsayılan tarayıcı açılamadı. Sistem ayarlarından varsayılan tarayıcıyı kontrol edin.")
        }
    }

    function activateItem(sourceType, sourceRow) {
        errorBannerText = ""
        if (sourceType === "app") {
            if (plasmoidRoot.allAppsModel && sourceRow >= 0 && sourceRow < plasmoidRoot.allAppsModel.count) {
                plasmoidRoot.allAppsModel.trigger(sourceRow, "", null)
                plasmoidRoot.closeLauncher()
            }
        } else if (sourceType === "milou") {
            if (sourceRow >= 0 && sourceRow < milouModel.rowCount()) {
                milouModel.run(milouModel.index(sourceRow, 0))
                plasmoidRoot.closeLauncher()
            }
        }
    }

    function triggerCurrent() {
        if (webRowSelected || combinedModel.count === 0) {
            openWebSearch()
            return
        }
        const idx = Math.max(0, Math.min(resultsList.currentIndex, combinedModel.count - 1))
        const item = combinedModel.get(idx)
        if (item) {
            activateItem(item.sourceType, item.sourceRow)
        }
    }

    function moveDown() {
        if (combinedModel.count === 0) {
            webRowSelected = true
            return
        }
        if (webRowSelected) {
            webRowSelected = false
            resultsList.currentIndex = 0
        } else if (resultsList.currentIndex + 1 < combinedModel.count) {
            resultsList.currentIndex += 1
        } else {
            webRowSelected = true
        }
    }

    function moveUp() {
        if (combinedModel.count === 0) {
            webRowSelected = true
            return
        }
        if (webRowSelected) {
            webRowSelected = false
            resultsList.currentIndex = combinedModel.count - 1
        } else if (resultsList.currentIndex > 0) {
            resultsList.currentIndex -= 1
        } else {
            webRowSelected = true
        }
    }

    function rebuildResults() {
        combinedModel.clear()
        errorBannerText = ""
        const q = trimmedQuery
        if (q.length === 0) {
            webRowSelected = false
            resultsList.currentIndex = 0
            return
        }

        const qTr = normalizeTr(q)
        const qAscii = normalizeAscii(q)
        const appMatches = []
        const seenAppKeys = {}

        // 1. Anlık deterministik yerel uygulama araması (AppsModel)
        const appCount = appCache.count
        for (let i = 0; i < appCount; i++) {
            const entry = appCache.objectAt(i)
            if (!entry) continue
            const nameStr = entry.title || ""
            const descStr = entry.subtitle || ""
            const nameTr = normalizeTr(nameStr)
            const descTr = normalizeTr(descStr)
            const nameAscii = normalizeAscii(nameStr)
            const descAscii = normalizeAscii(descStr)
            const acroTr = extractAcronym(nameTr)
            const acroAscii = extractAcronym(nameAscii)

            let score = 0
            if (nameTr === qTr || nameAscii === qAscii) {
                score = 100
            } else if (nameTr.startsWith(qTr) || nameAscii.startsWith(qAscii)) {
                score = 85
            } else if (acroTr.startsWith(qTr) || acroAscii.startsWith(qAscii)) {
                score = 72
            } else if (nameTr.indexOf(qTr) !== -1 || nameAscii.indexOf(qAscii) !== -1) {
                score = 60
            } else if (isFuzzyMatch(qTr, nameTr) || isFuzzyMatch(qAscii, nameAscii)) {
                score = 45
            } else if (descTr.indexOf(qTr) !== -1 || descAscii.indexOf(qAscii) !== -1) {
                score = 30
            }

            if (score > 0) {
                appMatches.push({
                    score: score,
                    sourceRow: entry.sourceRow,
                    title: nameStr,
                    subtitle: descStr
                })
                seenAppKeys[nameTr] = true
            }
        }

        appMatches.sort(function (a, b) {
            if (b.score !== a.score) return b.score - a.score
            return a.title.localeCompare(b.title, "tr")
        })

        const maxApps = Math.min(appMatches.length, 12)
        for (let i = 0; i < maxApps; i++) {
            const m = appMatches[i]
            combinedModel.append({
                group: i18n("Uygulamalar"),
                sourceType: "app",
                sourceRow: m.sourceRow,
                title: m.title,
                subtitle: m.subtitle
            })
        }

        // 2. KRunner / Milou ikincil sonuçları (dosyalar, hesap makinesi, sistem ayarları, web kısayolları)
        const milouCount = milouCache.count
        let addedMilou = 0
        for (let j = 0; j < milouCount && addedMilou < 10; j++) {
            const mEntry = milouCache.objectAt(j)
            if (!mEntry) continue
            const mTitle = mEntry.title || ""
            if (mTitle.length === 0) continue
            const mKey = normalizeTr(mTitle)
            if (seenAppKeys[mKey]) continue

            const sub = mEntry.subtitle || mEntry.category || ""
            combinedModel.append({
                group: i18n("KRunner / Diğer"),
                sourceType: "milou",
                sourceRow: mEntry.sourceRow,
                title: mTitle,
                subtitle: sub
            })
            seenAppKeys[mKey] = true
            addedMilou += 1
        }

        webRowSelected = (combinedModel.count === 0)
        resultsList.currentIndex = combinedModel.count > 0 ? 0 : -1
    }

    onTrimmedQueryChanged: {
        rebuildTimer.restart()
    }

    Timer {
        id: rebuildTimer
        interval: 25
        repeat: false
        onTriggered: searchViewRoot.rebuildResults()
    }

    // Kurulu tüm uygulamalar için rol-tabanlı önbellek (QIcon'u doğrudan korur)
    Instantiator {
        id: appCache
        model: plasmoidRoot.allAppsModel
        delegate: QtObject {
            required property int index
            required property var model
            readonly property int sourceRow: index
            readonly property string title: model.display || ""
            readonly property string subtitle: model.description || ""
            readonly property var icon: model.decoration
        }
        onObjectAdded: if (searchViewRoot.trimmedQuery.length > 0) rebuildTimer.restart()
        onObjectRemoved: if (searchViewRoot.trimmedQuery.length > 0) rebuildTimer.restart()
    }

    // KRunner / Milou sonuç modeli
    Milou.ResultsModel {
        id: milouModel
        queryString: searchViewRoot.trimmedQuery
        limit: 15
    }

    Instantiator {
        id: milouCache
        model: milouModel
        delegate: QtObject {
            required property int index
            required property var model
            readonly property int sourceRow: index
            readonly property string title: model.display || ""
            readonly property string subtitle: model.subtext || ""
            readonly property string category: model.category || ""
            readonly property var icon: model.decoration
        }
        onObjectAdded: if (searchViewRoot.trimmedQuery.length > 0) rebuildTimer.restart()
        onObjectRemoved: if (searchViewRoot.trimmedQuery.length > 0) rebuildTimer.restart()
    }

    ListModel {
        id: combinedModel
    }

    // Kopyalandı buzlu cam toast bildirimi (akıcı solma + ölçek animasyonu)
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: visible ? (toastLabel.implicitHeight + 12) : 0
        radius: 10
        antialiasing: true
        opacity: searchViewRoot.toastText.length > 0 ? 1.0 : 0.0
        scale: searchViewRoot.toastText.length > 0 ? 1.0 : 0.95
        visible: opacity > 0.01
        color: Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.28 : 0.16)
        border.width: 1
        border.color: Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, 0.42)

        Behavior on opacity { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: fullRoot.animFast; easing.type: Easing.OutCubic } }

        QQC2.Label {
            id: toastLabel
            anchors.fill: parent
            anchors.margins: 6
            text: searchViewRoot.toastText
            font.pixelSize: 12
            font.weight: Font.Medium
            color: fullRoot.primaryText
            elide: Text.ElideRight
        }
    }

    // Hata / uyarı geri bildirim bandı (ör. varsayılan tarayıcı tanımlı değilse)
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: errorLabel.implicitHeight + 14
        radius: 10
        antialiasing: true
        visible: searchViewRoot.errorBannerText.length > 0
        color: Qt.rgba(0.90, 0.25, 0.25, fullRoot.isDarkGlass ? 0.28 : 0.14)
        border.width: 1
        border.color: Qt.rgba(0.90, 0.25, 0.25, 0.40)

        QQC2.Label {
            id: errorLabel
            anchors.fill: parent
            anchors.margins: 7
            text: searchViewRoot.errorBannerText
            font.pixelSize: 12
            color: fullRoot.primaryText
            wrapMode: Text.WordWrap
        }
    }

    // Gruplanmış sonuç listesi ("Uygulamalar" + "KRunner / Diğer")
    ListView {
        id: resultsList
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: 0
        highlightMoveDuration: fullRoot.animFast

        add: Transition {
            NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: fullRoot.animFast; easing.type: Easing.OutCubic }
        }

        model: combinedModel

        QQC2.ScrollBar.vertical: GlassScrollBar {
            fullRoot: searchViewRoot.fullRoot
        }

        section.property: "group"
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
            required property string sourceType
            required property int sourceRow
            required property string title
            required property string subtitle

            Accessible.role: Accessible.ListItem
            Accessible.name: title
            Accessible.description: subtitle

            readonly property bool isSelected: !searchViewRoot.webRowSelected && resultsList.currentIndex === index
            readonly property var iconSource: {
                if (sourceType === "app") {
                    const obj = appCache.objectAt(sourceRow)
                    return (obj && obj.icon) ? obj.icon : "application-x-executable"
                }
                const mObj = milouCache.objectAt(sourceRow)
                return (mObj && mObj.icon) ? mObj.icon : "system-search"
            }

            color: isSelected
                   ? Qt.rgba(fullRoot.accentColor.r, fullRoot.accentColor.g, fullRoot.accentColor.b, fullRoot.isDarkGlass ? 0.22 : 0.14)
                   : (rowMouse.containsMouse ? fullRoot.itemHoverBg : "transparent")

            Behavior on color { ColorAnimation { duration: fullRoot.animMicro } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 12

                Kirigami.Icon {
                    implicitWidth: 28
                    implicitHeight: 28
                    source: resultRow.iconSource
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    QQC2.Label {
                        Layout.fillWidth: true
                        text: resultRow.title
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: fullRoot.primaryText
                        elide: Text.ElideRight
                    }

                    QQC2.Label {
                        Layout.fillWidth: true
                        text: resultRow.subtitle
                        visible: text.length > 0
                        font.pixelSize: 11
                        color: fullRoot.secondaryText
                        elide: Text.ElideRight
                    }
                }

                // Tek tıkla panoya kopyala düğmesi (hesap makinesi, birim çevirme vb. sonuçlar için)
                Rectangle {
                    id: copyBtn
                    implicitWidth: 26
                    implicitHeight: 26
                    radius: 8
                    antialiasing: true
                    visible: resultRow.sourceType === "milou" && (rowMouse.containsMouse || copyMouse.containsMouse || resultRow.isSelected)
                    color: copyMouse.containsMouse ? fullRoot.pillHoverBg : "transparent"

                    Kirigami.Icon {
                        anchors.centerIn: parent
                        source: "edit-copy"
                        implicitWidth: 14
                        implicitHeight: 14
                        color: fullRoot.secondaryText
                    }

                    MouseArea {
                        id: copyMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: searchViewRoot.copyResultText(resultRow.title)
                    }

                    QQC2.ToolTip.visible: copyMouse.containsMouse
                    QQC2.ToolTip.text: i18n("Panoya kopyala")
                }
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                anchors.rightMargin: copyBtn.visible ? 34 : 0
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: {
                    searchViewRoot.webRowSelected = false
                    resultsList.currentIndex = resultRow.index
                }
                onClicked: searchViewRoot.activateItem(resultRow.sourceType, resultRow.sourceRow)
            }
        }

        // Yerel eşleşme yokken anlaşılır boş durum mesajı
        ColumnLayout {
            anchors.centerIn: parent
            visible: combinedModel.count === 0 && !milouModel.querying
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
                text: i18n("Eşleşen uygulama veya yerel sonuç bulunamadı")
                font.pixelSize: 13
                font.weight: Font.Medium
                color: fullRoot.secondaryText
            }

            QQC2.Label {
                Layout.alignment: Qt.AlignHCenter
                text: i18n("Aşağıdan web'de aramak için Enter'a basın")
                font.pixelSize: 11
                color: fullRoot.secondaryText
                opacity: 0.8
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

    // Grup 3: Her zaman erişilebilir "Web'de Ara" satırı
    Rectangle {
        id: webSearchRow
        Layout.fillWidth: true
        implicitHeight: 46
        radius: 12
        antialiasing: true
        visible: searchViewRoot.trimmedQuery.length > 0

        Accessible.role: Accessible.Button
        Accessible.name: i18n("Web'de ara: \"%1\"", searchViewRoot.trimmedQuery)

        readonly property bool isHighlighted: searchViewRoot.webRowSelected || combinedModel.count === 0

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
