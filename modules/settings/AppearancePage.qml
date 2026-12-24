import QtQuick
import QtQuick.Layouts
import qs.services
import qs.utils

ColumnLayout {
    spacing: 2

    SettingSection {
        Layout.topMargin: 0
        title: I18n.tr("Tema")
    }

    SettingRow {
        label: I18n.tr("Mode warna")
        description: I18n.tr("Warna dibuat ulang dari wallpaper aktif")

        SettingCycle {
            options: ["dark", "light"]
            format: v => v === "dark" ? I18n.tr("Gelap") : I18n.tr("Terang")
            value: Config.colorMode
            onPicked: v => {
                Config.set("colorMode", v);
                if (Wallpaper.current)
                    Wallpaper.set(Wallpaper.current);
            }
        }
    }

    SettingRow {
        label: I18n.tr("Font teks")
        description: I18n.tr("Harus sudah terinstall")

        SettingCycle {
            labelWidth: 160
            options: ["Space Grotesk", "Rubik", "Inter", "Noto Sans"]
            value: Config.fontSans
            onPicked: v => Config.set("fontSans", v)
        }
    }

    SettingRow {
        label: I18n.tr("Font kode")
        description: I18n.tr("Untuk perintah shell dan path")

        SettingCycle {
            labelWidth: 160
            options: ["Space Mono", "JetBrains Mono", "IBM Plex Mono", "Fira Code"]
            value: Config.fontFamily
            onPicked: v => Config.set("fontFamily", v)
        }
    }

    SettingRow {
        label: I18n.tr("Ikon monokrom")
        description: I18n.tr("Ikon aplikasi abu-abu, berwarna saat dipilih")

        SettingToggle {
            checked: Config.monoIcons
            onToggled: v => Config.set("monoIcons", v)
        }
    }

    SettingRow {
        label: I18n.tr("Palet aktif")
        description: I18n.tr("Dari wallpaper lewat matugen")

        ColorSwatches {}
    }

    SettingSection {
        title: I18n.tr("Efek")
    }

    SettingRow {
        label: I18n.tr("Bingkai layar")
        description: I18n.tr("Garis di sekeliling layar, bukan hanya bar di atas")

        SettingToggle {
            checked: Config.frameEnabled
            onToggled: v => Config.set("frameEnabled", v)
        }
    }

    SettingRow {
        label: I18n.tr("Tebal bingkai")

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
        label: I18n.tr("Shader CRT di lockscreen")
        description: I18n.tr("Jalankan scripts/build-shaders.sh dulu")

        SettingToggle {
            checked: Config.crtShader
            onToggled: v => Config.set("crtShader", v)
        }
    }

    SettingRow {
        label: I18n.tr("Kecepatan animasi")
        description: I18n.tr("Semua durasi animasi ikut berubah")

        SettingCycle {
            options: ["cepat", "normal", "lambat"]
            format: v => I18n.tr(v)
            value: Config.animSpeed
            onPicked: v => Config.set("animSpeed", v)
        }
    }
}
