import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils
import "../../utils/Matrix.js" as Matrix

ColumnLayout {
    spacing: Appearance.spacing.large

    component Key: StyledText {
        Layout.preferredWidth: 96
        color: Appearance.colors.textDim
    }

    component Value: StyledText {
        Layout.fillWidth: true
        elide: Text.ElideRight
    }

    RowLayout {
        spacing: Appearance.spacing.huge * 2

        MatrixDisplay {
            Layout.alignment: Qt.AlignTop
            pitch: 9
            color: Appearance.colors.primary
            frame: Matrix.text("me")
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: Appearance.spacing.normal
            rowSpacing: 4

            Key {
                text: I18n.tr("Versi")
            }
            Value {
                text: "2.0.0"
            }
            Key {
                text: "OS"
            }
            Value {
                text: UserInfo.distro
            }
            Key {
                text: "Kernel"
            }
            Value {
                text: UserInfo.kernel
            }
            Key {
                text: "Config"
            }
            Value {
                text: Paths.config
            }
            Key {
                text: "Repo"
            }
            Value {
                text: "github.com/Adomancer/me-shell"
            }
            Key {
                text: I18n.tr("Lisensi")
            }
            Value {
                text: "GPL-3.0"
            }
        }
    }

    SettingSection {
        title: I18n.tr("Terinspirasi dari")
    }

    StyledText {
        Layout.fillWidth: true
        text: I18n.tr("Caelestia (struktur drawer, popout, prompt starship, gaya terminal), end-4 (jendela settings), JaKooLit (keybind dan pembagian file Hyprland), serpantinum (keybind bawaan, ide lirik kata per kata), Material Design 3 (peran warna), Nothing dan Teenage Engineering (gaya visual; tidak berafiliasi)")
        color: Appearance.colors.textDim
        wrapMode: Text.Wrap
    }
}
