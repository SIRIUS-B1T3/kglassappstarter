import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: appearancePage

    property alias cfg_backgroundStyle: bgStyleCombo.currentIndex
    property alias cfg_glassTheme: themeCombo.currentIndex
    property alias cfg_useCustomBgColors: customColorsCheck.checked
    property string cfg_darkBgColor: "#1c212b"
    property string cfg_lightBgColor: "#f2f5fa"
    property alias cfg_glassOpacity: opacitySlider.value
    property alias cfg_blurAmount: blurSlider.value
    property alias cfg_blurContrast: contrastSlider.value
    property alias cfg_blurIntensity: intensitySlider.value
    property alias cfg_blurSaturation: saturationSlider.value
    property alias cfg_cornerRadius: radiusSpin.value
    property alias cfg_gridDensity: densityCombo.currentIndex
    property alias cfg_popupAlign: alignCombo.currentIndex
    property alias cfg_popupCorner: cornerCombo.currentIndex
    property alias cfg_popupGap: gapSpin.value
    property alias cfg_popupOffsetX: offsetXSpin.value
    property int cfg_popupWidth: 480
    property int cfg_popupHeight: 592

    property bool blurPluginLoaded: false
    property bool kwinBlurEffectOn: true
    property int kwinBlurStrength: 10
    property int kwinNoiseStrength: 2
    property bool _kwinLoaded: false

    P5Support.DataSource {
        id: kwinExec
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            kwinExec.disconnectSource(sourceName)
            if (sourceName.indexOf("##READ_KWIN_BLUR##") >= 0) {
                const lines = (data["stdout"] || "").trim().split("\n")
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (line.indexOf("STRENGTH=") === 0) {
                        const v = parseInt(line.substring(9), 10)
                        if (!isNaN(v) && v >= 1 && v <= 15) appearancePage.kwinBlurStrength = v
                    } else if (line.indexOf("NOISE=") === 0) {
                        const n = parseInt(line.substring(6), 10)
                        if (!isNaN(n) && n >= 0 && n <= 14) appearancePage.kwinNoiseStrength = n
                    }
                }
                appearancePage._kwinLoaded = true
            }
        }
    }

    Timer {
        id: kwinApplyTimer
        interval: 120
        repeat: false
        onTriggered: {
            const s = Math.max(1, Math.min(15, Math.round(appearancePage.kwinBlurStrength)))
            const n = Math.max(0, Math.min(14, Math.round(appearancePage.kwinNoiseStrength)))
            const cmd = "kwriteconfig6 --file kwinrc --group Effect-blur --key BlurStrength " + s
                      + " && kwriteconfig6 --file kwinrc --group Effect-blur --key NoiseStrength " + n
                      + " && qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.reconfigureEffect blur >/dev/null 2>&1 || true"
            kwinExec.connectSource(cmd)
        }
    }

    Component.onCompleted: {
        try {
            const h = Qt.createQmlObject('import "blur" as KGlassBlur\nKGlassBlur.BlurHelper {}', appearancePage, "cfgBlurCheck")
            if (h) {
                appearancePage.blurPluginLoaded = true
                appearancePage.kwinBlurEffectOn = !!h.isBlurAvailable()
                h.destroy()
            }
        } catch (e) {
            appearancePage.blurPluginLoaded = false
        }
        const readCmd = "echo '##READ_KWIN_BLUR##'; "
                      + "s=$(kreadconfig6 --file kwinrc --group Effect-blur --key BlurStrength 2>/dev/null); "
                      + "n=$(kreadconfig6 --file kwinrc --group Effect-blur --key NoiseStrength 2>/dev/null); "
                      + "echo \"STRENGTH=${s:-10}\"; echo \"NOISE=${n:-2}\""
        kwinExec.connectSource(readCmd)
    }

    ColorDialog {
        id: darkColorDialog
        title: i18n("Karanlık Tema Arka Plan Rengi")
        selectedColor: appearancePage.cfg_darkBgColor
        onAccepted: appearancePage.cfg_darkBgColor = String(selectedColor)
    }

    ColorDialog {
        id: lightColorDialog
        title: i18n("Aydınlık Tema Arka Plan Rengi")
        selectedColor: appearancePage.cfg_lightBgColor
        onAccepted: appearancePage.cfg_lightBgColor = String(selectedColor)
    }

    Kirigami.FormLayout {
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Buzlu Cam ve Tema Renkleri")
        }

        QQC2.ComboBox {
            id: bgStyleCombo
            Kirigami.FormData.label: i18n("Arka Plan Stili:")
            model: [
                i18n("Plasma Teması (Standart Çerçeve)"),
                i18n("Çerçevesiz Canlı Buzlu Cam (Önerilen)"),
                i18n("Duvar Kağıdı Camı (Statik)")
            ]
        }

        QQC2.ComboBox {
            id: themeCombo
            Kirigami.FormData.label: i18n("Cam Teması:")
            model: [
                i18n("Açık Buzlu Cam"),
                i18n("Koyu Buzlu Cam"),
                i18n("Otomatik (Plasma Teması)")
            ]
        }

        QQC2.CheckBox {
            id: customColorsCheck
            Kirigami.FormData.label: i18n("Özel Tema Renkleri:")
            text: i18n("Karanlık ve aydınlık tema için özel kart rengi kullan")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Karanlık Tema Rengi:")
            visible: customColorsCheck.checked
            spacing: 8

            QQC2.Button {
                implicitWidth: 44
                implicitHeight: 28
                onClicked: darkColorDialog.open()
                background: Rectangle {
                    radius: 6
                    color: appearancePage.cfg_darkBgColor
                    border.width: 1
                    border.color: Kirigami.Theme.disabledTextColor
                }
            }

            QQC2.Label {
                text: appearancePage.cfg_darkBgColor
                font.family: "monospace"
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Aydınlık Tema Rengi:")
            visible: customColorsCheck.checked
            spacing: 8

            QQC2.Button {
                implicitWidth: 44
                implicitHeight: 28
                onClicked: lightColorDialog.open()
                background: Rectangle {
                    radius: 6
                    color: appearancePage.cfg_lightBgColor
                    border.width: 1
                    border.color: Kirigami.Theme.disabledTextColor
                }
            }

            QQC2.Label {
                text: appearancePage.cfg_lightBgColor
                font.family: "monospace"
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Cam Saydamlığı:")

            QQC2.Slider {
                id: opacitySlider
                from: 0.25
                to: 0.96
                stepSize: 0.02
                Layout.preferredWidth: 160
            }

            QQC2.Label {
                text: Math.round(opacitySlider.value * 100) + "%"
            }
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: bgStyleCombo.currentIndex === 1 && (!appearancePage.blurPluginLoaded || !appearancePage.kwinBlurEffectOn)
            type: Kirigami.MessageType.Warning
            text: !appearancePage.blurPluginLoaded
                  ? i18n("Canlı KWin bulanıklık eklentisi bu sistemde derlenmemiş. Etkinleştirmek için cmake ve g++ (Arch: pacman -S cmake gcc ninja) kurup install.sh betiğini tekrar çalıştırın.")
                  : i18n("KWin 'Bulanıklık (Blur)' masaüstü efekti kapalı görünüyor. Sistem Ayarları → Masaüstü Efektleri'nden Bulanıklık efektini açın.")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("KWin Bulanıklık Oranı:")
            visible: bgStyleCombo.currentIndex === 1 || bgStyleCombo.currentIndex === 0

            QQC2.Slider {
                id: kwinBlurSlider
                from: 1
                to: 15
                stepSize: 1
                value: appearancePage.kwinBlurStrength
                Layout.preferredWidth: 160
                onMoved: {
                    appearancePage.kwinBlurStrength = Math.round(value)
                    if (appearancePage._kwinLoaded) kwinApplyTimer.restart()
                }
            }

            QQC2.Label {
                text: Math.round(kwinBlurSlider.value) + " / 15"
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Cam Kumlanması (Noise):")
            visible: bgStyleCombo.currentIndex === 1 || bgStyleCombo.currentIndex === 0

            QQC2.Slider {
                id: kwinNoiseSlider
                from: 0
                to: 14
                stepSize: 1
                value: appearancePage.kwinNoiseStrength
                Layout.preferredWidth: 160
                onMoved: {
                    appearancePage.kwinNoiseStrength = Math.round(value)
                    if (appearancePage._kwinLoaded) kwinApplyTimer.restart()
                }
            }

            QQC2.Label {
                text: Math.round(kwinNoiseSlider.value) + " / 14"
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Arka Plan Kontrastı:")
            visible: bgStyleCombo.currentIndex === 0 || bgStyleCombo.currentIndex === 1

            QQC2.Slider {
                id: contrastSlider
                from: 0.50
                to: 2.00
                stepSize: 0.05
                Layout.preferredWidth: 160
            }

            QQC2.Label {
                text: Math.round(contrastSlider.value * 100) + "%"
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Arka Plan Parlaklığı:")
            visible: bgStyleCombo.currentIndex === 0 || bgStyleCombo.currentIndex === 1

            QQC2.Slider {
                id: intensitySlider
                from: 0.50
                to: 1.80
                stepSize: 0.05
                Layout.preferredWidth: 160
            }

            QQC2.Label {
                text: Math.round(intensitySlider.value * 100) + "%"
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Arka Plan Doygunluğu:")
            visible: bgStyleCombo.currentIndex === 0 || bgStyleCombo.currentIndex === 1

            QQC2.Slider {
                id: saturationSlider
                from: 0.00
                to: 2.50
                stepSize: 0.05
                Layout.preferredWidth: 160
            }

            QQC2.Label {
                text: Math.round(saturationSlider.value * 100) + "%"
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Bulanıklık Yoğunluğu:")
            visible: bgStyleCombo.currentIndex === 2

            QQC2.Slider {
                id: blurSlider
                from: 0.20
                to: 1.0
                stepSize: 0.05
                Layout.preferredWidth: 160
            }

            QQC2.Label {
                text: Math.round(blurSlider.value * 100) + "%"
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Köşe Yuvarlaklığı (Radius):")

            QQC2.Slider {
                id: radiusSlider
                from: 0
                to: 40
                stepSize: 1
                value: radiusSpin.value
                Layout.preferredWidth: 160
                onMoved: radiusSpin.value = Math.round(value)
            }

            QQC2.SpinBox {
                id: radiusSpin
                from: 0
                to: 40
                editable: true
            }

            QQC2.Label {
                text: "px"
                opacity: 0.7
            }
        }

        QQC2.ComboBox {
            id: densityCombo
            Kirigami.FormData.label: i18n("Izgara Yoğunluğu:")
            model: [
                i18n("Kompakt (Küçük Simgeler)"),
                i18n("Dengeli (Varsayılan)"),
                i18n("Geniş (Büyük Simgeler)")
            ]
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Panel Hizalama ve Boyut")
        }

        QQC2.ComboBox {
            id: alignCombo
            Kirigami.FormData.label: i18n("Popup Hizalama:")
            model: [
                i18n("Akıllı Otomatik"),
                i18n("Buton Soluna Hizala"),
                i18n("Butona Göre Ortala"),
                i18n("Buton Sağına Hizala"),
                i18n("Sabit Ekran Konumu")
            ]
        }

        QQC2.ComboBox {
            id: cornerCombo
            Kirigami.FormData.label: i18n("Sabit Konum:")
            visible: alignCombo.currentIndex === 4
            model: [
                i18n("Sol Üst"),
                i18n("Orta Üst"),
                i18n("Sağ Üst"),
                i18n("Sol Alt"),
                i18n("Orta Alt (Panel Ortası)"),
                i18n("Sağ Alt")
            ]
        }

        QQC2.SpinBox {
            id: gapSpin
            Kirigami.FormData.label: i18n("Panel Boşluğu (px):")
            from: 0
            to: 48
        }

        QQC2.SpinBox {
            id: offsetXSpin
            Kirigami.FormData.label: i18n("Yatay Kaydırma (px):")
            from: -400
            to: 400
            stepSize: 4
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Pencere Boyutu:")
            spacing: 10

            QQC2.Label {
                text: appearancePage.cfg_popupWidth + " × " + appearancePage.cfg_popupHeight + " px"
            }

            QQC2.Button {
                text: i18n("Varsayılana Sıfırla")
                icon.name: "edit-undo"
                enabled: appearancePage.cfg_popupWidth !== 480 || appearancePage.cfg_popupHeight !== 592
                onClicked: {
                    appearancePage.cfg_popupWidth = 480
                    appearancePage.cfg_popupHeight = 592
                }
            }
        }
    }
}
