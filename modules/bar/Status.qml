import QtQuick
import qs.components
import qs.services
import qs.utils

// Ikon status di kanan bar. Hover = popout. Klik jaringan/bluetooth menyematkan popoutnya, klik suara/baterai
// membuka panel Sistem, klik lonceng membuka Notifikasi. Klik kanan di mana saja = Sistem. Scroll = volume.
Row {
    id: root

    readonly property string netIcon: {
        if (Network.ethernet)
            return "lan";
        if (!Network.wifiEnabled)
            return "signal_wifi_off";
        if (!Network.connected)
            return "signal_wifi_statusbar_not_connected";
        const s = Network.signal;
        return s > 75 ? "signal_wifi_4_bar" : s > 50 ? "network_wifi_3_bar" : s > 25 ? "network_wifi_2_bar" : "network_wifi_1_bar";
    }
    readonly property string volIcon: Audio.muted ? "volume_off" : Audio.volume < 0.01 ? "volume_mute" : Audio.volume < 0.5 ? "volume_down" : "volume_up"

    component StatusIcon: StyledRect {
        id: item

        property string popout: ""
        // Panel yang dibuka saat diklik; kosong = sematkan popoutnya
        property string panel: ""
        default property alias content: inner.data
        readonly property bool open: DrawerState.popoutPinned && DrawerState.popout === popout || panel === "notifs" && DrawerState.active === panel

        anchors.verticalCenter: parent?.verticalCenter
        implicitWidth: inner.implicitWidth + Appearance.padding.small * 2
        implicitHeight: Config.barHeight - 6
        radius: height / 2
        color: open ? Appearance.colors.surfaceContainerHigh : "transparent"

        Row {
            id: inner

            anchors.centerIn: parent
            spacing: 4
        }

        StateLayer {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    DrawerState.toggle("system");
                else if (item.panel !== "")
                    DrawerState.toggle(item.panel);
                else
                    trigger.pin();
            }
            onWheel: event => Audio.setVolume(Math.max(0, Math.min(1, Audio.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
        }

        PopoutTrigger {
            id: trigger

            popout: item.popout
        }
    }

    spacing: 2

    // Indikator privasi: ada aplikasi yang sedang memakai mikrofon atau mengambil video
    Row {
        anchors.verticalCenter: parent.verticalCenter
        visible: Audio.micUsers.length > 0 || Audio.videoUsers.length > 0
        rightPadding: Appearance.spacing.small
        spacing: 2

        MaterialIcon {
            visible: Audio.micUsers.length > 0
            text: "mic"
            fill: 1
            color: Appearance.colors.primary
        }

        MaterialIcon {
            visible: Audio.videoUsers.length > 0
            text: "videocam"
            fill: 1
            color: Appearance.colors.primary
        }
    }

    // Hanya ada kalau ada yang belum dibersihkan atau mode senyap menyala
    StatusIcon {
        visible: Notifs.list.length > 0 || Notifs.dnd
        panel: "notifs"

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: Notifs.dnd ? "notifications_off" : "notifications"
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: Notifs.list.length > 0
            text: Math.min(Notifs.list.length, 99)
            font.pixelSize: Appearance.font.size.smaller
        }
    }

    StatusIcon {
        popout: "network"

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: root.netIcon
        }

        // VPN aktif: gembok kecil di samping ikon jaringan
        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: Network.vpnActive
            text: "vpn_lock"
            font.pixelSize: Appearance.font.size.larger
            color: Appearance.colors.primary
        }
    }

    StatusIcon {
        visible: BluetoothService.available && BluetoothService.devices.length > 0
        popout: "bluetooth"

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: "bluetooth_connected"
        }
    }

    StatusIcon {
        popout: "audio"
        panel: "system"

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: root.volIcon
            color: Audio.muted ? Appearance.colors.outline : Appearance.colors.text
        }
    }

    StatusIcon {
        visible: Battery.available
        popout: "battery"
        panel: "system"

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: Battery.plugged
            text: Battery.charging ? "bolt" : "power"
            fill: 1
            font.pixelSize: Appearance.font.size.larger
            color: Battery.charging ? Appearance.colors.primary : Appearance.colors.textDim
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: `${Math.round(Battery.percentage * 100)}%`
            color: Battery.low ? Appearance.colors.error : Appearance.colors.text
            font.pixelSize: Appearance.font.size.smaller
        }
    }
}
