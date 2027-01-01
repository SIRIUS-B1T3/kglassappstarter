import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// Duvar kağıdının popup altındaki bölgesini bulanıklaştırıp anti-aliased yuvarlatılmış cam kart çizer
Item {
    id: g

    property string wallpaper: ""
    property real radius: 22
    property color tintColor: Qt.rgba(0.95, 0.96, 0.98, 0.68)
    property color outerBorderColor: Qt.rgba(0.0, 0.0, 0.0, 0.12)
    property color innerHighlightColor: Qt.rgba(1.0, 1.0, 1.0, 0.72)
    property real blurAmount: 0.85
    property bool active: false
    property point origin: Qt.point(0, 0)
    readonly property bool ready: wp.status === Image.Ready && wallpaper !== "" && width > 0 && height > 0

    function update() {
        var p = g.mapToGlobal(0, 0)
        origin = Qt.point(p.x - Screen.virtualX, p.y - Screen.virtualY)
    }

    onActiveChanged: {
        if (active) {
            update()
            settle.restart()
            refresh.restart()
        }
    }
    onWallpaperChanged: refresh.restart()
    onWidthChanged: update()
    onHeightChanged: update()

    Timer {
        id: settle
        interval: 350
        onTriggered: g.update()
    }

    Image {
        id: wp
        x: 0
        y: 0
        width: Screen.width
        height: Screen.height
        source: g.wallpaper ? "file://" + encodeURI(g.wallpaper) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize.height: Screen.height
    }

    ShaderEffectSource {
        id: ses
        sourceItem: wp
        hideSource: true
        visible: false
        live: false
        recursive: false
        sourceRect: Qt.rect(g.origin.x, g.origin.y, g.width, g.height)
        textureSize: Qt.size(Math.max(1, Math.round(g.width / 2)), Math.max(1, Math.round(g.height / 2)))
        onSourceRectChanged: scheduleUpdate()
    }

    Timer {
        id: refresh
        interval: 30
        onTriggered: {
            if (g.ready) ses.scheduleUpdate()
        }
    }

    Connections {
        target: g
        function onOriginChanged() { refresh.restart() }
        function onReadyChanged() { refresh.restart() }
    }

    Connections {
        target: g.Window.window
        enabled: g.active && g.Window.window !== null
        function onXChanged() { g.update() }
        function onYChanged() { g.update() }
        function onVisibleChanged() {
            if (g.Window.window && g.Window.window.visible) {
                g.update()
                refresh.restart()
            }
        }
    }

    Rectangle {
        id: mask
        anchors.fill: parent
        radius: g.radius
        antialiasing: true
        smooth: true
        visible: false
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4
    }

    MultiEffect {
        anchors.fill: parent
        source: ses
        visible: g.ready
        smooth: true
        antialiasing: true
        blurEnabled: true
        blur: g.blurAmount
        blurMax: 48
        saturation: 0.25
        brightness: 0.04
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.42
        maskSpreadAtMin: 0.18
        autoPaddingEnabled: false
    }

    // Buzlu cam renk katmanı ve dış kenarlık (tema değişiminde pürüzsüz renk geçişi)
    Rectangle {
        anchors.fill: parent
        radius: g.radius
        antialiasing: true
        color: g.ready
               ? g.tintColor
               : Qt.rgba(g.tintColor.r, g.tintColor.g, g.tintColor.b, Math.max(0.86, g.tintColor.a))
        border.width: 1
        border.color: g.outerBorderColor

        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

        // İnce iç cam parıltısı (yükseltilmiş cam kenar efekti)
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, parent.radius - 1)
            antialiasing: true
            color: "transparent"
            border.width: 1
            border.color: g.innerHighlightColor

            Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        }
    }
}
