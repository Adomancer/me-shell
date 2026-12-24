import QtQuick
import QtQuick.Layouts
import qs.services
import qs.utils

ColumnLayout {
    spacing: 2

    // Menit idle; 0 ditampilkan sebagai "mati"
    component Minutes: SettingStepper {
        from: 0
        to: 60
        stepSize: 5
        labelWidth: 80
        format: v => v === 0 ? I18n.tr("mati") : I18n.tr("%1 mnt", v)
    }

    SettingSection {
        Layout.topMargin: 0
        title: "Idle"
    }

    SettingRow {
        label: I18n.tr("Kunci layar")
        description: I18n.tr("Setelah sekian menit tanpa input. Mode Tetap menyala menahan semuanya")

        Minutes {
            value: Config.idleLockMinutes
            onPicked: v => Config.set("idleLockMinutes", v)
        }
    }

    SettingRow {
        label: I18n.tr("Matikan layar")

        Minutes {
            value: Config.idleScreenOffMinutes
            onPicked: v => Config.set("idleScreenOffMinutes", v)
        }
    }

    SettingRow {
        label: "Suspend"

        Minutes {
            value: Config.idleSuspendMinutes
            onPicked: v => Config.set("idleSuspendMinutes", v)
        }
    }

    SettingRow {
        label: I18n.tr("Tahan saat media diputar")
        description: I18n.tr("Layar tidak terkunci atau mati selama lagu/video jalan")

        SettingToggle {
            checked: Config.idleInhibitMedia
            onToggled: v => Config.set("idleInhibitMedia", v)
        }
    }

    SettingSection {
        title: I18n.tr("Lampu malam")
    }

    SettingRow {
        label: I18n.tr("Suhu warna")
        description: NightLight.available ? I18n.tr("Makin kecil makin hangat") : I18n.tr("hyprsunset belum terinstall")

        SettingStepper {
            from: 2500
            to: 6000
            stepSize: 250
            labelWidth: 80
            unit: " K"
            value: Config.nightLightTemp
            onPicked: v => Config.set("nightLightTemp", v)
        }
    }

    SettingSection {
        title: I18n.tr("Tangkap layar")
    }

    SettingRow {
        label: I18n.tr("Folder screenshot")

        SettingText {
            value: Config.raw("screenshotDir")
            onCommitted: v => Config.set("screenshotDir", v.trim() || "~/Pictures/Screenshots")
        }
    }

    SettingRow {
        label: I18n.tr("Folder rekaman")
        description: Recorder.available ? "" : I18n.tr("wf-recorder belum terinstall")

        SettingText {
            value: Config.raw("recordingDir")
            onCommitted: v => Config.set("recordingDir", v.trim() || "~/Videos/Recordings")
        }
    }

    SettingRow {
        label: I18n.tr("Rekam suara")
        description: I18n.tr("Ikut merekam audio dari output default")

        SettingToggle {
            checked: Config.recordAudio
            onToggled: v => Config.set("recordAudio", v)
        }
    }

    SettingSection {
        title: "Clipboard"
    }

    SettingRow {
        label: I18n.tr("Riwayat clipboard")
        description: Clipboard.available ? I18n.tr("Buka dengan ; di launcher") : I18n.tr("cliphist belum terinstall")

        SettingToggle {
            checked: Config.clipboardHistory
            onToggled: v => Config.set("clipboardHistory", v)
        }
    }

    SettingSection {
        title: I18n.tr("Update")
    }

    SettingRow {
        label: I18n.tr("Cek update paket")
        description: Updates.available ? (Updates.count > 0 ? I18n.tr("%1 paket bisa diperbarui", Updates.count) : I18n.tr("Tiap jam lewat %1", Updates.manager === "dnf" ? "dnf" : "checkupdates")) : I18n.tr("Butuh dnf atau pacman-contrib (checkupdates)")

        SettingToggle {
            checked: Config.updateCheck
            onToggled: v => Config.set("updateCheck", v)
        }
    }
}
