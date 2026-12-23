import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

ColumnLayout {
    spacing: 2

    SettingRow {
        label: "Isi dan tata letak"
        description: "Pilih gaya siap pakai atau susun sendiri elemennya"

        TextButton {
            type: "filled"
            icon: "dashboard_customize"
            text: "Atur"
            onClicked: Session.editLock()
        }
    }

    SettingRow {
        label: "Wallpaper lockscreen"
        description: "Path gambar; kosong = sama dengan desktop"

        SettingText {
            value: Config.raw("lockWallpaper")
            placeholder: "ikut desktop"
            onCommitted: v => Config.set("lockWallpaper", v.trim())
        }
    }
}
