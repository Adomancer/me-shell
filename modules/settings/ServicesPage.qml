import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

ColumnLayout {
    id: root

    property bool confirmClearUsage: false

    spacing: 2

    SettingSection {
        Layout.topMargin: 0
        title: I18n.tr("Cuaca")
    }

    SettingRow {
        label: I18n.tr("Lokasi")
        description: I18n.tr("Nama kota untuk wttr.in; kosong = otomatis dari IP")

        SettingText {
            value: Config.weatherLocation
            placeholder: I18n.tr("otomatis")
            onCommitted: v => Config.set("weatherLocation", v.trim())
        }
    }

    SettingSection {
        title: I18n.tr("Notifikasi")
    }

    SettingRow {
        label: I18n.tr("Durasi popup")
        description: I18n.tr("Notifikasi kritis tidak hilang sendiri")

        SettingStepper {
            from: 2
            to: 15
            unit: I18n.tr(" dtk")
            value: Config.notifTimeout
            onPicked: v => Config.set("notifTimeout", v)
        }
    }

    SettingRow {
        label: I18n.tr("Jangan ganggu")
        description: I18n.tr("Popup disembunyikan, riwayat tetap tersimpan")

        SettingToggle {
            checked: Notifs.dnd
            onToggled: v => Notifs.dnd = v
        }
    }

    SettingRow {
        label: I18n.tr("Popup saat fullscreen")
        description: I18n.tr("Mati = popup ditahan selama game/video fullscreen, tetap masuk riwayat")

        SettingToggle {
            checked: Config.notifsInFullscreen
            onToggled: v => Config.set("notifsInFullscreen", v)
        }
    }

    SettingSection {
        title: "Audio"
    }

    SettingRow {
        label: "Visualizer (cava)"
        description: Cava.available ? I18n.tr("Titik-titik yang bergerak mengikuti suara, di panel Musik, lockscreen, dan desktop") : I18n.tr("cava belum terinstall")

        SettingToggle {
            checked: Config.cavaEnabled
            onToggled: v => Config.set("cavaEnabled", v)
        }
    }

    SettingRow {
        label: I18n.tr("Lirik")
        description: I18n.tr("Judul dan penyanyi dikirim ke lrclib.net untuk mencari lirik; hasilnya disimpan di cache")

        SettingToggle {
            checked: Config.lyricsEnabled
            onToggled: v => Config.set("lyricsEnabled", v)
        }
    }

    SettingRow {
        label: I18n.tr("Lirik kata per kata")
        description: I18n.tr("Judul dan penyanyi juga dikirim ke NetEase (music.163.com). Lagu Indonesia umumnya hanya punya waktu per baris")

        SettingToggle {
            enabled: Config.lyricsEnabled
            checked: Config.lyricsWords
            onToggled: v => Config.set("lyricsWords", v)
        }
    }

    SettingRow {
        label: I18n.tr("Lirik huruf latin")
        description: I18n.tr("Lirik Jepang, Korea, dan aksara lain ditulis cara bacanya. Diproses di komputer ini dengan mecab (Jepang) dan uconv dari paket icu")

        SettingToggle {
            enabled: Config.lyricsEnabled
            checked: Config.lyricsRomanize
            onToggled: v => Config.set("lyricsRomanize", v)
        }
    }

    SettingSection {
        title: I18n.tr("Waktu penggunaan")
    }

    SettingRow {
        label: I18n.tr("Catat penggunaan aplikasi")
        description: I18n.tr("Lokal saja; hanya aplikasi fokus, tanpa judul jendela atau URL")

        SettingToggle {
            checked: Config.usageEnabled
            onToggled: v => Config.set("usageEnabled", v)
        }
    }

    SettingRow {
        label: I18n.tr("Batas tidak aktif")
        description: I18n.tr("Berhenti mencatat setelah tidak ada input. Mode Tetap menyala tidak menahannya")

        SettingStepper {
            from: 1
            to: 30
            unit: I18n.tr(" mnt")
            value: Config.usageIdleMinutes
            onPicked: v => Config.set("usageIdleMinutes", v)
        }
    }

    SettingRow {
        label: I18n.tr("Hitung media aktif")
        description: I18n.tr("Opsional, mati secara bawaan. Hanya pemutar MPRIS yang sedang memutar dan cocok dengan aplikasi fokus yang melewati batas tidak aktif; bukan pemutaran latar belakang. Jeda pelacakan, layar terkunci, dan aplikasi dikecualikan tetap menghentikan pencatatan")

        SettingToggle {
            checked: Config.usageMediaAware === true
            onToggled: v => Config.set("usageMediaAware", v)
        }
    }

    SettingRow {
        label: I18n.tr("Simpan riwayat")
        description: I18n.tr("Data yang lebih lama dihapus otomatis; mengurangi batas menghapus data lama")

        SettingStepper {
            from: 21
            to: 365
            unit: I18n.tr(" hari")
            value: Config.usageRetentionDays
            onPicked: v => Config.set("usageRetentionDays", v)
        }
    }

    SettingRow {
        label: I18n.tr("Aplikasi dikecualikan")
        description: I18n.tr("ID aplikasi dipisah koma, misalnya firefox, org.telegram.desktop; riwayat lama tetap ada")

        SettingText {
            value: Config.usageExcludedApps.join(", ")
            placeholder: "firefox, kitty"
            onCommitted: v => Config.set("usageExcludedApps", v.split(",").map(id => id.trim()).filter(id => id !== ""))
        }
    }

    SettingRow {
        label: I18n.tr("Hapus riwayat penggunaan")
        description: I18n.tr("Tidak dapat dibatalkan; jika pencatatan aktif, data baru akan dicatat lagi")

        TextButton {
            text: root.confirmClearUsage ? I18n.tr("Ya, hapus semua") : I18n.tr("Hapus riwayat")
            icon: "delete_outline"
            type: root.confirmClearUsage ? "filled" : "tonal"
            onClicked: {
                if (root.confirmClearUsage) {
                    Usage.clearHistory();
                    root.confirmClearUsage = false;
                    clearConfirmation.stop();
                } else {
                    root.confirmClearUsage = true;
                    clearConfirmation.restart();
                }
            }
        }
    }

    Timer {
        id: clearConfirmation
        interval: 5000
        onTriggered: root.confirmClearUsage = false
    }

    SettingSection {
        title: I18n.tr("Jaringan")
    }

    SettingRow {
        label: "Wi-Fi"
        description: Network.connected ? I18n.tr("Terhubung ke %1", Network.ssid) : "nmcli radio wifi"

        SettingToggle {
            checked: Network.wifiEnabled
            onToggled: v => Network.setWifi(v)
        }
    }

    SettingRow {
        label: "Bluetooth"
        description: BluetoothService.available ? I18n.tr("%1 perangkat terhubung", BluetoothService.devices.length) : I18n.tr("Tidak ada adapter Bluetooth")

        SettingToggle {
            enabled: BluetoothService.available
            checked: BluetoothService.enabled
            onToggled: BluetoothService.toggle()
        }
    }
}
