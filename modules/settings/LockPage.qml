import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

ColumnLayout {
    spacing: 2

    SettingRow {
        label: I18n.tr("Isi dan tata letak")
        description: I18n.tr("Pilih gaya siap pakai atau susun sendiri elemennya")

        TextButton {
            type: "filled"
            icon: "dashboard_customize"
            text: I18n.tr("Atur")
            onClicked: Session.editLock()
        }
    }

    SettingRow {
        label: I18n.tr("Wallpaper lockscreen")
        description: I18n.tr("Path gambar; kosong = sama dengan desktop")

        SettingText {
            value: Config.raw("lockWallpaper")
            placeholder: I18n.tr("ikut desktop")
            onCommitted: v => Config.set("lockWallpaper", v.trim())
        }
    }
}
