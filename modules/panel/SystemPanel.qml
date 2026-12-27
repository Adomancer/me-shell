import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils
import qs.modules.bar.popouts

// Sistem: suara, kecerahan, toggle, pemakaian mesin, profil daya, dan sesi.
Item {
    id: root

    property bool shown: false
    // Rincian proses dan jaringan
    property bool detailed: false

    implicitWidth: 380
    implicitHeight: col.implicitHeight

    Binding {
        target: SystemStats
        property: "detailed"
        value: root.shown && root.detailed
    }

    component Toggle: DeckKey {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.alignment: Qt.AlignTop
    }

    // Meter jarum, persentasenya, lalu nama dan rinciannya
    component Stat: ColumnLayout {
        id: stat

        property string label
        property string detail
        property real level: 0

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        spacing: 2

        Gauge {
            Layout.alignment: Qt.AlignHCenter
            value: stat.level
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Appearance.spacing.small
            text: `${Math.round(stat.level * 100)}%`
            font.pixelSize: Appearance.font.size.large
            font.weight: Font.Medium
            color: stat.level > 0.9 ? Appearance.colors.error : Appearance.colors.text
        }

        Caption {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: stat.detail === "" ? stat.label : `${stat.label} ${stat.detail}`
            elide: Text.ElideRight
        }
    }

    ColumnLayout {
        id: col

        width: parent.width
        spacing: Appearance.spacing.large

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.spacing.normal

            LevelTile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                icon: Audio.muted ? "volume_off" : "volume_up"
                label: Audio.muted ? I18n.tr("Bisu") : "Volume"
                muted: Audio.muted
                value: Audio.volume
                onMoved: v => Audio.setVolume(v)
                onIconClicked: Audio.toggleMute()
            }

            LevelTile {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                visible: Brightness.available
                icon: "light_mode"
                label: I18n.tr("Kecerahan")
                value: Brightness.value
                onMoved: v => Brightness.set(v)
            }
        }

        GridLayout {
            Layout.fillWidth: true
            // Dengan dua tombol me-mote jadi dua baris berisi empat
            columns: Remote.available ? 4 : 6
            rowSpacing: Appearance.spacing.large
            columnSpacing: Appearance.spacing.small

            Toggle {
                icon: Audio.micMuted ? "mic_off" : "mic"
                label: I18n.tr("Mikrofon")
                on: !Audio.micMuted
                onClicked: Audio.toggleMic()
            }

            Toggle {
                icon: "do_not_disturb_on"
                label: I18n.tr("Senyap")
                on: Notifs.dnd
                onClicked: Notifs.toggleDnd()
            }

            Toggle {
                icon: "nightlight"
                label: I18n.tr("Lampu malam")
                on: NightLight.enabled
                onClicked: NightLight.toggle()
            }

            Toggle {
                icon: "coffee"
                label: I18n.tr("Tetap menyala")
                on: Idle.inhibited
                onClicked: Idle.toggleInhibit()
            }

            Toggle {
                icon: "sports_esports"
                label: I18n.tr("Mode game")
                on: GameMode.enabled
                onClicked: GameMode.toggle()
            }

            Toggle {
                icon: Network.vpnActive ? "vpn_lock" : "vpn_key"
                label: "VPN"
                on: Network.vpnActive
                onClicked: Network.vpns.length > 0 ? Network.toggleVpn() : Toaster.show("vpn_key_off", I18n.tr("Belum ada VPN"), I18n.tr("Tambahkan profil VPN/WireGuard di NetworkManager"), "")
            }

            // me-mote, hanya kalau terpasang
            Toggle {
                visible: Remote.available
                icon: "smartphone"
                label: Remote.phones.length > 0 ? I18n.tr("HP tersambung") : I18n.tr("Remote HP")
                on: Remote.enabled
                onClicked: Remote.setEnabled(!Remote.enabled)
            }

            Toggle {
                visible: Remote.available
                icon: "bedtime_off"
                label: I18n.tr("Siaga")
                on: Remote.standby
                onClicked: Remote.setStandby(!Remote.standby)
            }
        }

        ProfilePicker {
            Layout.fillWidth: true
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Appearance.spacing.small

            RowLayout {
                Layout.fillWidth: true
                spacing: Appearance.spacing.large

                Stat {
                    label: "CPU"
                    level: SystemStats.cpu
                    detail: SystemStats.temp > 0 ? `${Math.round(SystemStats.temp)}°` : ""
                }

                Stat {
                    label: I18n.tr("Memori")
                    level: SystemStats.memory
                    detail: `${SystemStats.memUsedGiB.toFixed(1)} GiB`
                }

                Stat {
                    label: "Disk"
                    level: SystemStats.disk
                    detail: `${Math.round(SystemStats.diskUsedGiB)} GiB`
                }
            }

            // Rincian: jaringan, GPU, dan proses paling rakus
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.detailed
                spacing: Appearance.spacing.small

                RowLayout {
                    Layout.fillWidth: true

                    StyledText {
                        Layout.fillWidth: true
                        text: I18n.tr("Unduh dan unggah")
                        color: Appearance.colors.textDim
                    }

                    StyledText {
                        text: `${SystemStats.formatSpeed(SystemStats.netRx)}, ${SystemStats.formatSpeed(SystemStats.netTx)}`
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: SystemStats.gpuTemp > 0

                    StyledText {
                        Layout.fillWidth: true
                        text: I18n.tr("Suhu GPU")
                        color: Appearance.colors.textDim
                    }

                    StyledText {
                        text: `${Math.round(SystemStats.gpuTemp)}°`
                    }
                }

                Graph {
                    Layout.fillWidth: true
                    Layout.topMargin: Appearance.spacing.small
                    implicitHeight: 56
                    grid: false
                    values: SystemStats.cpuHistory
                }

                Repeater {
                    model: SystemStats.topProcs

                    RowLayout {
                        id: proc

                        required property var modelData

                        Layout.fillWidth: true

                        StyledText {
                            Layout.fillWidth: true
                            text: proc.modelData.name
                            elide: Text.ElideRight
                        }

                        StyledText {
                            text: `${proc.modelData.cpu.toFixed(1)}%`
                            color: Appearance.colors.textDim
                        }
                    }
                }
            }

            TextButton {
                Layout.leftMargin: -Appearance.padding.normal
                type: "text"
                text: root.detailed ? I18n.tr("Sembunyikan rincian") : I18n.tr("Proses dan jaringan")
                onClicked: root.detailed = !root.detailed
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.spacing.small

            Caption {
                Layout.fillWidth: true
                text: I18n.tr("Menyala %1", UserInfo.uptime)
                elide: Text.ElideRight
            }

            IconButton {
                icon: "settings"
                onClicked: DrawerState.open("settings")
            }

            IconButton {
                icon: "lock"
                onClicked: {
                    DrawerState.close();
                    Session.lock();
                }
            }

            IconButton {
                icon: "power_settings_new"
                onClicked: DrawerState.open("session")
            }
        }
    }
}
