import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.components
import qs.services
import qs.utils
import qs.modules.bar
import qs.modules.bar.popouts
import qs.modules.cheatsheet
import qs.modules.panel
import qs.modules.launcher
import qs.modules.session
import qs.modules.notifs
import qs.modules.overview
import qs.modules.settings
import qs.modules.toasts

// Satu window transparan per monitor. Bar, bingkai layar, dan semua drawer digambar sebagai satu
// bentuk menyatu; drawer tumbuh dari tepi bingkai. Input hanya ditangkap di area yang terlihat (mask).
Scope {
    id: root

    required property ShellScreen modelData

    readonly property bool here: DrawerState.screen === "" || DrawerState.screen === modelData.name
    readonly property string active: here ? DrawerState.active : ""
    // Drawer yang terbuka karena hover tidak mengambil fokus keyboard (kursor yang lewat
    // tidak boleh memotong ketikan); setelah diklik (disematkan) baru mengambil fokus
    readonly property bool grabbing: active !== "" && !DrawerState.hoverOpened
    readonly property bool focused: (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
    readonly property int frame: Appearance.frame.thickness
    // Tepi bawah bar; 0 saat bar disembunyikan
    property real barHeight: DrawerState.barHidden ? 0 : Config.barHeight

    Behavior on barHeight {
        Anim {}
    }
    // Kursor masih di pemicu atau di drawer yang dibuka dengan hover. Satu nilai gabungan supaya
    // pindah dari pemicu ke drawer tidak sempat dianggap "keluar".
    readonly property bool hoverInside: bar.clockHovered || center.hovered

    onHoverInsideChanged: {
        if (DrawerState.hoverOpened && root.here)
            hoverInside ? DrawerState.hoverHold() : DrawerState.hoverLeave();
    }

    // Window kosong yang hanya memesan ruang (exclusive zone) untuk bar dan bingkai
    component Exclusion: PanelWindow {
        screen: root.modelData
        color: "transparent"
        mask: Region {}
        WlrLayershell.namespace: "me-shell-exclusion"
        implicitWidth: 1
        implicitHeight: 1
    }

    Exclusion {
        exclusiveZone: DrawerState.barHidden ? root.frame : Config.barHeight
        anchors.top: true
        anchors.left: true
        anchors.right: true
    }
    Exclusion {
        exclusiveZone: root.frame
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
    }
    Exclusion {
        exclusiveZone: root.frame
        anchors.left: true
        anchors.top: true
        anchors.bottom: true
    }
    Exclusion {
        exclusiveZone: root.frame
        anchors.right: true
        anchors.top: true
        anchors.bottom: true
    }

    PanelWindow {
        id: win

        screen: root.modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "me-shell"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: root.grabbing ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        mask: Region {
            regions: [
                Region {
                    item: bar
                },
                Region {
                    item: center
                },
                Region {
                    item: side
                },
                Region {
                    item: launcher
                },
                Region {
                    item: session
                },
                Region {
                    item: popups
                },
                Region {
                    item: settings
                },
                Region {
                    item: cheatsheet
                },
                Region {
                    item: popout
                },
                Region {
                    item: toasts
                },
                Region {
                    item: overview
                }
            ]
        }

        // Kursor diam sebentar di jam = panel Hari ini
        Timer {
            id: clockHover

            interval: 250
            onTriggered: DrawerState.hoverOpen("today", root.modelData.name)
        }

        Connections {
            target: bar

            function onClockHoveredChanged(): void {
                if (bar.clockHovered && Config.hoverOpen && DrawerState.active === "")
                    clockHover.restart();
                else
                    clockHover.stop();
            }
        }

        // Mode Tetap menyala atau media yang diputar: tahan idle (juga untuk hypridle kalau dipakai)
        IdleInhibitor {
            window: win
            enabled: Idle.holding
        }

        // Klik di luar drawer = tutup
        HyprlandFocusGrab {
            windows: [win]
            active: root.grabbing
            onCleared: DrawerState.close()
        }

        // Launcher tidak punya panel: layar meredup dan isinya ditulis langsung di atasnya
        Rectangle {
            anchors.fill: parent
            visible: opacity > 0
            opacity: launcher.shown ? 0.97 : 0
            color: Appearance.colors.surface

            Behavior on opacity {
                Anim {
                    duration: Appearance.anim.durations.small
                }
            }
        }

        // Semua latar dalam satu Shape, dengan bayangan lembut tipis di sekelilingnya. Layer ini hanya
        // dirender ulang saat bentuknya berubah (drawer buka/tutup), bukan saat isi bar berubah.
        Item {
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                blurMax: 18
                shadowBlur: 1
                shadowColor: Appearance.alpha(Appearance.colors.shadow, 0.35)
            }

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                Frame {
                    screenWidth: win.width
                    screenHeight: win.height
                    barHeight: root.barHeight
                }
                PanelShape {
                    wrapper: center
                    edge: "top"
                }
                CornerShape {
                    wrapper: side
                }
                PanelShape {
                    wrapper: overview
                    edge: "top"
                }
                PanelShape {
                    wrapper: session
                    edge: "right"
                }
                CornerShape {
                    wrapper: popups
                }
                PanelShape {
                    wrapper: popout.cornered ? nowhere : popout
                    edge: "top"
                }
                CornerShape {
                    wrapper: popout.cornered ? popout : nowhere
                }
                CornerShape {
                    wrapper: toasts
                    edge: "bottom"
                }
            }
        }

        // Pasangan kosong untuk bentuk popout yang sedang tidak dipakai
        Item {
            id: nowhere

            x: -100
        }

        Bar {
            id: bar

            y: root.barHeight - height
            width: parent.width
            window: win
            focused: root.focused
        }

        Component {
            id: todayPanel

            TodayPanel {}
        }
        Component {
            id: musicPanel

            MusicPanel {}
        }
        Component {
            id: focusPanel

            FocusPanel {}
        }
        Component {
            id: usagePanel

            UsagePanel {}
        }
        Component {
            id: systemPanel

            SystemPanel {}
        }
        Component {
            id: notifsPanel

            NotifsPanel {}
        }

        // Panel di bawah jam
        Wrapper {
            id: center

            edge: "top"
            shown: DrawerState.centerPanels.includes(root.active)
            x: Math.round((parent.width - width) / 2)
            y: root.barHeight

            LazyContent {
                wrapper: center
                sourceComponent: PanelHost {
                    maxHeight: win.height - root.barHeight - root.frame - Appearance.spacing.huge
                    pages: ({
                            today: todayPanel,
                            music: musicPanel,
                            focus: focusPanel,
                            usage: usagePanel
                        })
                }
            }
        }

        // Panel di pojok kanan atas
        Wrapper {
            id: side

            edge: "top"
            shown: DrawerState.sidePanels.includes(root.active)
            x: parent.width - root.frame - width
            y: root.barHeight

            LazyContent {
                wrapper: side
                sourceComponent: PanelHost {
                    maxHeight: win.height - root.barHeight - root.frame - Appearance.spacing.huge
                    pages: ({
                            system: systemPanel,
                            notifs: notifsPanel
                        })
                }
            }
        }

        Wrapper {
            id: overview

            edge: "top"
            shown: root.active === "overview"
            x: Math.round((parent.width - width) / 2)
            y: root.barHeight

            LazyContent {
                wrapper: overview
                sourceComponent: Overview {
                    screenWidth: win.width
                    screenHeight: win.height
                }
            }
        }

        Wrapper {
            id: launcher

            edge: "top"
            instant: true
            shown: root.active === "launcher"
            x: Math.round((parent.width - width) / 2)
            // Baris ketikan tetap di tempat; daftar yang panjang tumbuh ke bawah
            y: Math.round(parent.height * 0.26)

            LazyContent {
                wrapper: launcher
                sourceComponent: Launcher {}
            }
        }

        Wrapper {
            id: session

            edge: "right"
            shown: root.active === "session"
            x: parent.width - root.frame - width
            y: Math.round((parent.height - height) / 2)

            LazyContent {
                wrapper: session
                sourceComponent: SessionMenu {}
            }
        }

        Wrapper {
            id: popups

            edge: "top"
            // Panel di pojok yang sama menggantikannya
            shown: list.count > 0 && !side.shown
            x: parent.width - root.frame - width
            y: root.barHeight

            Popups {
                id: list

                active: root.focused
            }
        }

        // Popout bar: turun dari bar di bawah ikon yang di-hover. Titik tengahnya meluncur
        // saat kursor pindah ikon, ukurannya ikut halaman yang tampil.
        Wrapper {
            id: popout

            property real cx: DrawerState.popoutX

            edge: "top"
            shown: Config.barPopouts && DrawerState.popout !== "" && DrawerState.popoutScreen === root.modelData.name
            // Dekat tepi kanan popout menempel ke pojok, tidak menyisakan celah sempit
            readonly property bool cornered: cx + width / 2 > win.width - root.frame - Appearance.frame.rounding * 2

            x: cornered ? win.width - root.frame - width : Math.round(Math.max(root.frame + Appearance.frame.rounding, cx - width / 2))
            y: root.barHeight

            Behavior on cx {
                enabled: popout.visible

                Anim {
                    duration: Appearance.anim.durations.normal
                    easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                }
            }

            Popouts {}
        }

        // Pojok kanan bawah: kabar singkat dari shell
        Wrapper {
            id: toasts

            edge: "bottom"
            shown: Toaster.toasts.length > 0 && root.focused
            x: parent.width - root.frame - width
            y: parent.height - root.frame - height

            ToastList {}
        }

        SettingsWindow {
            id: settings

            anchors.centerIn: parent
            shown: root.active === "settings"
        }

        Cheatsheet {
            id: cheatsheet

            anchors.centerIn: parent
            shown: root.active === "cheatsheet"
        }
    }
}
