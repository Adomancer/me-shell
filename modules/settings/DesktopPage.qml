import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

ColumnLayout {
    spacing: 2

    SettingRow {
        label: "Widget desktop"
        description: "Jam, lirik, musik, kalender, dan lainnya di atas wallpaper"

        SettingToggle {
            checked: DesktopWidgets.enabled
            onToggled: v => DesktopWidgets.setEnabled(v)
        }
    }

    SettingRow {
        label: "Isi dan tata letak"
        description: "Pilih gaya siap pakai atau susun sendiri. Klik kanan pada widget juga membuka ini"

        TextButton {
            type: "filled"
            icon: "dashboard_customize"
            text: "Atur"
            onClicked: Session.editDesktop(0)
        }
    }
}
