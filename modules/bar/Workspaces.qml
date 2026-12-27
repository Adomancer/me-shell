import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs.components
import qs.services
import qs.utils

// Workspace menurut isinya: ikon aplikasi di dalamnya, dan judul window yang sedang dipakai di workspace aktif. Yang
// kosong cukup titik. Dengan setting barApps mati, semuanya titik.
Row {
    id: root

    readonly property int activeId: Hyprland.focusedWorkspace?.id ?? 1
    // Minimal sebanyak setting; bertambah kalau workspace yang lebih tinggi dipakai
    readonly property int count: Math.min(10, Math.max(Config.workspaces, activeId, ...Hyprland.workspaces.values.map(w => w.id)))
    // Lebar terpanjang judul window
    property int titleWidth: 280

    function windows(id: int): var {
        return Hyprland.toplevels.values.filter(t => t.workspace?.id === id);
    }

    function appIdOf(t: var): string {
        return t.wayland?.appId || t.lastIpcObject?.class || "";
    }

    spacing: 2

    Repeater {
        model: root.count

        StyledRect {
            id: cell

            required property int index
            readonly property int wsId: index + 1
            readonly property bool isActive: wsId === root.activeId
            readonly property var windows: root.windows(wsId)
            readonly property bool filled: windows.length > 0
            // Satu ikon per aplikasi, paling banyak tiga
            readonly property var apps: Config.barApps ? [...new Set(windows.map(root.appIdOf).filter(a => a !== ""))].slice(0, 3) : []
            readonly property string title: {
                const t = Hyprland.activeToplevel;
                return isActive && Config.barApps && t?.workspace?.id === wsId ? t.title ?? "" : "";
            }

            anchors.verticalCenter: parent?.verticalCenter
            implicitWidth: apps.length > 0 ? content.implicitWidth + (isActive ? Appearance.padding.normal : Appearance.padding.small) * 2 : isActive ? 30 : 18
            implicitHeight: Config.barHeight - 8
            radius: height / 2
            color: isActive && apps.length > 0 ? Appearance.colors.surfaceContainerHigh : "transparent"
            clip: true

            Behavior on implicitWidth {
                Anim {
                    duration: Appearance.anim.durations.normal
                    easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                }
            }

            StyledRect {
                anchors.centerIn: parent
                visible: cell.apps.length === 0
                width: cell.isActive ? 20 : 6
                height: 6
                radius: 3
                color: cell.isActive ? Appearance.colors.primary : cell.filled ? Appearance.colors.text : Appearance.colors.surfaceContainerHighest

                Behavior on width {
                    Anim {
                        easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                    }
                }
            }

            Row {
                id: content

                anchors.verticalCenter: parent.verticalCenter
                x: cell.isActive ? Appearance.padding.normal : Appearance.padding.small
                spacing: Appearance.spacing.small

                Repeater {
                    model: cell.apps

                    Item {
                        id: app

                        required property string modelData
                        // Kosong kalau aplikasinya tidak punya ikon di tema
                        readonly property string path: {
                            // Daftar aplikasi dimuat sesudah shell jalan; dibaca di sini supaya ikonnya dicari ulang
                            DesktopEntries.applications.values.length;
                            return Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData)?.icon || modelData, true);
                        }

                        anchors.verticalCenter: parent?.verticalCenter
                        implicitWidth: 17
                        implicitHeight: 17
                        opacity: cell.isActive || mouseLayer.containsMouse ? 1 : 0.8

                        AppIcon {
                            visible: app.path !== ""
                            size: 17
                            source: app.path
                            lit: cell.isActive || mouseLayer.containsMouse
                        }

                        MaterialIcon {
                            anchors.centerIn: parent
                            visible: app.path === ""
                            text: "web_asset"
                            font.pixelSize: 17
                        }
                    }
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: cell.title !== ""
                    leftPadding: 2
                    width: Math.min(implicitWidth, root.titleWidth)
                    text: cell.title
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                }
            }

            StateLayer {
                id: mouseLayer

                acceptedButtons: Qt.LeftButton | Qt.RightButton
                // Klik kanan = overview
                onClicked: mouse => mouse.button === Qt.RightButton ? DrawerState.toggle("overview") : Hypr.focusWorkspace(cell.wsId)
            }
        }
    }

    WheelHandler {
        onWheel: event => Hypr.focusWorkspace(event.angleDelta.y > 0 ? "r-1" : "r+1")
    }
}
