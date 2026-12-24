import QtQuick
import QtQuick.Layouts
import qs.utils

ColumnLayout {
    spacing: 2

    // "Language" selalu ikut tampil supaya pilihan ini ketemu walau bahasanya salah pilih
    SettingSection {
        Layout.topMargin: 0
        title: I18n.language === "en" ? I18n.tr("Bahasa") : `${I18n.tr("Bahasa")} (Language)`
    }

    SettingRow {
        label: I18n.tr("Bahasa antarmuka")

        SettingCycle {
            options: Object.keys(I18n.languages)
            value: I18n.language
            format: v => I18n.languages[v]
            onPicked: v => Config.set("language", v)
        }
    }

    SettingSection {
        title: I18n.tr("Jam")
    }

    SettingRow {
        label: I18n.tr("Format jam")
        description: I18n.tr("Format Qt, misalnya hh:mm:ss atau h:mm AP")

        SettingText {
            value: Config.raw("clockFormat")
            onCommitted: v => Config.set("clockFormat", v || "hh:mm")
        }
    }

    SettingSection {
        title: I18n.tr("Workspace")
    }

    SettingRow {
        label: I18n.tr("Jumlah workspace")
        description: I18n.tr("Jumlah minimal di bar; bertambah sendiri kalau workspace lebih tinggi dipakai")

        SettingStepper {
            from: 1
            to: 10
            value: Config.workspaces
            onPicked: v => Config.set("workspaces", v)
        }
    }

    SettingSection {
        title: I18n.tr("Panel")
    }

    SettingRow {
        label: I18n.tr("Buka dengan hover")
        description: I18n.tr("Arahkan kursor ke jam untuk membuka Hari ini")

        SettingToggle {
            checked: Config.hoverOpen
            onToggled: v => Config.set("hoverOpen", v)
        }
    }

    SettingSection {
        title: "Launcher"
    }

    SettingRow {
        label: I18n.tr("Hasil maksimal")
        description: I18n.tr("Jumlah aplikasi yang ditampilkan")

        SettingStepper {
            from: 4
            to: 16
            value: Config.launcherMaxResults
            onPicked: v => Config.set("launcherMaxResults", v)
        }
    }

    SettingSection {
        title: I18n.tr("Fokus")
    }

    SettingRow {
        label: I18n.tr("Durasi fokus")
        description: I18n.tr("Satu sesi pomodoro di panel Fokus")

        SettingStepper {
            from: 5
            to: 90
            stepSize: 5
            unit: I18n.tr(" mnt")
            value: Config.focusMinutes
            onPicked: v => Config.set("focusMinutes", v)
        }
    }

    SettingRow {
        label: I18n.tr("Durasi istirahat")
        description: I18n.tr("Mulai otomatis setelah sesi fokus selesai")

        SettingStepper {
            from: 1
            to: 30
            unit: I18n.tr(" mnt")
            value: Config.breakMinutes
            onPicked: v => Config.set("breakMinutes", v)
        }
    }
}
