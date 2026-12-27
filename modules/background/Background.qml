import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services
import qs.utils

// Wallpaper dirender oleh shell. Matikan dengan "renderWallpaper": false kalau pakai swww/hyprpaper.
Variants {
    model: Config.renderWallpaper ? Quickshell.screens : []

    PanelWindow {
        id: win

        required property ShellScreen modelData

        screen: modelData
        color: Appearance.colors.background
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "me-shell-background"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        HalftoneImage {
            anchors.fill: parent
            source: Wallpaper.current ? `file://${Wallpaper.current}` : ""
            duration: Appearance.anim.durations.extraLarge * 1.6
            // Pemilihnya sudah menampilkan gambar ini selayar penuh; jangan diulang di belakangnya
            animated: !Session.pickingWallpaper || Session.editorScreen !== win.modelData.name
        }
    }
}
