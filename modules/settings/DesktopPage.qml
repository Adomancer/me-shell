import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

ColumnLayout {
    spacing: 2

    SettingRow {
        label: I18n.tr("Widget desktop")
        description: I18n.tr("Jam, lirik, musik, kalender, dan lainnya di atas wallpaper")

        SettingToggle {
            checked: DesktopWidgets.enabled
            onToggled: v => DesktopWidgets.setEnabled(v)
        }
    }

    SettingRow {
        label: I18n.tr("Isi dan tata letak")
        description: I18n.tr("Pilih gaya siap pakai atau susun sendiri. Klik kanan pada widget juga membuka ini")

        TextButton {
            type: "filled"
            icon: "dashboard_customize"
            text: I18n.tr("Atur")
            onClicked: Session.editDesktop(0)
        }
    }

    SettingRow {
        label: I18n.tr("Jeda saat tertutup window")
        description: I18n.tr("Visualizer dan lirik di desktop berhenti selama window menutupinya. Matikan kalau window transparan dan ingin tetap terlihat")

        SettingToggle {
            checked: Config.desktopPause
            onToggled: v => Config.set("desktopPause", v)
        }
    }
}
