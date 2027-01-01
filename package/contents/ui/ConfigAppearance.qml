import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: appearancePage

    property alias cfg_backgroundStyle: bgStyleCombo.currentIndex
    property alias cfg_glassTheme: themeCombo.currentIndex
    property alias cfg_useCustomBgColors: customColorsCheck.checked
    property string cfg_darkBgColor: "#1c212b"
    property string cfg_lightBgColor: "#f2f5fa"
    property alias cfg_glassOpacity: opacitySlider.value
    property alias cfg_blurAmount: blurSlider.value
    property alias cfg_cornerRadius: radiusSpin.value
    property alias cfg_gridDensity: densityCombo.currentIndex
    property alias cfg_popupAlign: alignCombo.currentIndex
    property alias cfg_popupCorner: cornerCombo.currentIndex
    property alias cfg_popupGap: gapSpin.value
    property alias cfg_popupOffsetX: offsetXSpin.value
    property int cfg_popupWidth: 480
    property int cfg_popupHeight: 592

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

        QQC2.SpinBox {
            id: radiusSpin
            Kirigami.FormData.label: i18n("Köşe Yuvarlaklığı (px):")
            enabled: bgStyleCombo.currentIndex !== 0
            from: 8
            to: 32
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
