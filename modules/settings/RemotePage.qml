import QtQuick
import QtQuick.Layouts
import qs.services
import qs.utils

ColumnLayout {
    spacing: 2

    SettingSection {
        Layout.topMargin: 0
        title: I18n.tr("Sambungan")
    }

    SettingRow {
        label: I18n.tr("Remote HP")
        description: !Remote.running ? I18n.tr("Layanan me-mote tidak jalan; nyalakan untuk memulainya") : !Remote.enabled ? I18n.tr("HP tidak bisa menyambung, tapi tetap terpasang") : Remote.phones.length > 0 ? I18n.tr("Tersambung: %1", Remote.phones.join(", ")) : I18n.tr("Menunggu HP menyambung")

        SettingToggle {
            checked: Remote.enabled
            onToggled: v => Remote.setEnabled(v)
        }
    }

    SettingRow {
        label: I18n.tr("Claude di HP")
        description: I18n.tr("Halaman dan notifikasi Claude Code di aplikasi HP. Mematikannya menutup sesi yang dibuka dari HP")

        SettingToggle {
            checked: Remote.claude
            onToggled: v => Remote.setClaude(v)
        }
    }

    SettingSection {
        title: "Suspend"
    }

    SettingRow {
        label: I18n.tr("Siaga")
        description: Remote.standby && !Remote.holding ? I18n.tr("Belum berlaku selama Remote HP mati") : I18n.tr("Laptop tidak suspend sama sekali, juga saat ditutup, supaya HP selalu bisa menyambung. Layar tetap terkunci dan mati seperti biasa")

        SettingToggle {
            checked: Remote.standby
            onToggled: v => Remote.setStandby(v)
        }
    }

    SettingRow {
        label: I18n.tr("Waktu kunci, layar mati, dan suspend")
        description: I18n.tr("Diatur di halaman Sistem")
    }
}
