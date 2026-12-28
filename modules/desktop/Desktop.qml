import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import qs.components
import qs.services
import qs.utils
import "../../utils/Cover.js" as Cover

// Widget di atas wallpaper (layer Bottom, di bawah semua window). Isinya dari DesktopWidgets, disusun di DesktopEditor.
// Window terpisah dari Background supaya tetap jalan walau wallpaper dirender swww/hyprpaper.
// Input hanya ditangkap tepat di atas widget; klik kanan membuka editor.
Variants {
    model: DesktopWidgets.enabled && DesktopWidgets.items.length > 0 ? Quickshell.screens : []

    PanelWindow {
        id: win

        required property ShellScreen modelData
        // Window fullscreen menutupi semuanya, dan editor menggambar widgetnya sendiri: tidak ada yang perlu jalan
        readonly property bool covered: Session.locked || Session.editingDesktop || (Hyprland.monitorFor(modelData)?.activeWorkspace?.hasFullscreen ?? false)

        // Window tiled menutupi hampir semuanya: widgetnya tetap ada, tapi berhenti bergerak
        readonly property bool behind: {
            const ws = Hyprland.monitorFor(modelData)?.activeWorkspace;
            if (!Config.desktopPause || !ws)
                return false;
            return Cover.covered(Hyprland.toplevels.values.filter(t => t.workspace === ws).map(t => t.lastIpcObject), modelData);
        }
        property bool paused: false

        // Menunggu animasi window dan pindah workspace selesai; lanjutnya seketika
        onBehindChanged: {
            settle.stop();
            if (behind)
                settle.start();
            else
                paused = false;
        }
        Component.onCompleted: Hyprland.refreshToplevels()

        Timer {
            id: settle

            interval: 600
            onTriggered: win.paused = true
        }

        // lastIpcObject (letak dan ukuran window) baru berubah setelah refresh
        Connections {
            target: Hyprland

            function onRawEvent(event: HyprlandEvent): void {
                if (Config.desktopPause && ["openwindow", "closewindow", "movewindowv2", "changefloatingmode", "togglegroup", "workspacev2", "configreloaded"].includes(event.name))
                    refresh.restart();
            }
        }

        Timer {
            id: refresh

            interval: 100
            onTriggered: Hyprland.refreshToplevels()
        }

        screen: modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "me-shell-desktop"

        mask: Region {
            regions: zones.instances
        }

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Variants {
            id: zones

            model: (scene.item as DesktopScene)?.body.children ?? []

            Region {
                // null sesaat setelah widgetnya dibuang
                required property var modelData
                readonly property bool on: modelData?.solid ?? false

                x: modelData?.x ?? 0
                y: modelData?.y ?? 0
                width: on ? modelData.width : 0
                height: on ? modelData.height : 0
            }
        }

        Loader {
            id: scene

            anchors.fill: parent
            active: !win.covered

            sourceComponent: DesktopScene {
                id: content

                layout: DesktopWidgets.items
                paused: win.paused
                hideClock: DrawerState.active !== "" && DrawerState.screen === win.modelData.name
                opacity: 0
                onMenu: uid => Session.editDesktop(uid)

                transform: Translate {
                    id: rise

                    y: 24
                }

                // Masuk pelan dari bawah
                ParallelAnimation {
                    running: true

                    Anim {
                        target: content
                        property: "opacity"
                        to: 1
                        duration: Appearance.anim.durations.extraLarge
                    }
                    Anim {
                        target: rise
                        property: "y"
                        to: 0
                        duration: Appearance.anim.durations.extraLarge
                        easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                    }
                }
            }
        }
    }
}
