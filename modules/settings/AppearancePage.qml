import QtQuick
import QtQuick.Layouts
import qs.services
import qs.utils

ColumnLayout {
    spacing: 2

    SettingSection {
        Layout.topMargin: 0
        title: "Tema"
    }

    SettingRow {
        label: "Mode warna"
        description: "Warna dibuat ulang dari wallpaper aktif"

        SettingCycle {
            options: ["dark", "light"]
            format: v => v === "dark" ? "Gelap" : "Terang"
            value: Config.colorMode
            onPicked: v => {
                Config.set("colorMode", v);
                if (Wallpaper.current)
                    Wallpaper.set(Wallpaper.current);
            }
        }
    }

    SettingRow {
        label: "Font teks"
        description: "Harus sudah terinstall"

        SettingCycle {
            labelWidth: 160
            options: ["Space Grotesk", "Rubik", "Inter", "Noto Sans"]
            value: Config.fontSans
            onPicked: v => Config.set("fontSans", v)
        }
    }

    SettingRow {
        label: "Font kode"
        description: "Untuk perintah shell dan path"

        SettingCycle {
            labelWidth: 160
            options: ["Space Mono", "JetBrains Mono", "IBM Plex Mono", "Fira Code"]
            value: Config.fontFamily
            onPicked: v => Config.set("fontFamily", v)
        }
    }

    SettingRow {
        label: "Ikon monokrom"
        description: "Ikon aplikasi abu-abu, berwarna saat dipilih"

        SettingToggle {
            checked: Config.monoIcons
            onToggled: v => Config.set("monoIcons", v)
        }
    }

    SettingRow {
        label: "Palet aktif"
        description: "Dari wallpaper lewat matugen"

        ColorSwatches {}
    }

    SettingSection {
        title: "Efek"
    }

    SettingRow {
        label: "Bingkai layar"
        description: "Garis di sekeliling layar, bukan hanya bar di atas"

        SettingToggle {
            checked: Config.frameEnabled
            onToggled: v => Config.set("frameEnabled", v)
        }
    }

    SettingRow {
        label: "Tebal bingkai"

        SettingStepper {
            from: 4
            to: 20
            stepSize: 2
            unit: "px"
            value: Config.frameThickness
            onPicked: v => Config.set("frameThickness", v)
        }
    }

    SettingRow {
        label: "Shader CRT di lockscreen"
        description: "Jalankan scripts/build-shaders.sh dulu"

        SettingToggle {
            checked: Config.crtShader
            onToggled: v => Config.set("crtShader", v)
        }
    }

    SettingRow {
        label: "Kecepatan animasi"
        description: "Semua durasi animasi ikut berubah"

        SettingCycle {
            options: ["cepat", "normal", "lambat"]
            value: Config.animSpeed
            onPicked: v => Config.set("animSpeed", v)
        }
    }
}
