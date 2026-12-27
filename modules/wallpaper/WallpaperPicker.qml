import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services

// Pemilih wallpaper selayar penuh; isinya WallpaperField.
LazyLoader {
    active: Session.pickingWallpaper

    PanelWindow {
        screen: Quickshell.screens.find(s => s.name === Session.editorScreen) ?? Quickshell.screens[0]
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "me-shell-wallpaper"

        WallpaperField {
            anchors.fill: parent
            onDone: Session.pickingWallpaper = false
        }
    }
}
