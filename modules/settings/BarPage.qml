import QtQuick
import QtQuick.Layouts
import qs.utils

ColumnLayout {
    spacing: 2

    SettingRow {
        label: I18n.tr("Tinggi bar")
        description: ""

        SettingStepper {
            from: 24
            to: 48
            stepSize: 2
            unit: "px"
            value: Config.barHeight
            onPicked: v => Config.set("barHeight", v)
        }
    }

    SettingRow {
        label: I18n.tr("Aplikasi di workspace")
        description: I18n.tr("Ikon aplikasi dan judul window yang sedang dipakai, bukan titik")

        SettingToggle {
            checked: Config.barApps
            onToggled: v => Config.set("barApps", v)
        }
    }

    SettingRow {
        label: I18n.tr("Skala di tepi bar")
        description: I18n.tr("Jarumnya menunjukkan jam sekarang; berganti jadi posisi lagu, timer, volume, atau kecerahan")

        SettingToggle {
            checked: Config.barLine
            onToggled: v => Config.set("barLine", v)
        }
    }

    SettingRow {
        label: I18n.tr("Lagu yang diputar")
        description: I18n.tr("Cover kecil di sebelah jam; klik untuk panel Musik, klik tengah untuk putar atau jeda")

        SettingToggle {
            checked: Config.barShowMedia
            onToggled: v => Config.set("barShowMedia", v)
        }
    }

    SettingRow {
        label: I18n.tr("Popout saat hover")
        description: I18n.tr("Jaringan, Bluetooth, suara, baterai, dan lagu")

        SettingToggle {
            checked: Config.barPopouts
            onToggled: v => Config.set("barPopouts", v)
        }
    }

    SettingRow {
        label: "System tray"
        description: I18n.tr("Ikon aplikasi di kanan")

        SettingToggle {
            checked: Config.barShowTray
            onToggled: v => Config.set("barShowTray", v)
        }
    }
}
