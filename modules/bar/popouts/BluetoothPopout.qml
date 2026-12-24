import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

// Perangkat Bluetooth: klik untuk menyambung, memutus, atau memasangkan.
ColumnLayout {
    id: root

    readonly property int pageWidth: 320

    spacing: 2

    // Berhenti mencari saat popout ditutup
    Component.onDestruction: BluetoothService.setDiscovering(false)

    PopoutHeader {
        icon: "bluetooth"
        title: "Bluetooth"
        hasSwitch: true
        switchEnabled: BluetoothService.available
        checked: BluetoothService.enabled
        onToggled: BluetoothService.toggle()
    }

    Repeater {
        model: BluetoothService.enabled ? BluetoothService.all.slice(0, 8) : []

        ListRow {
            id: dev

            required property BluetoothDevice modelData
            readonly property bool connecting: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting

            icon: BluetoothService.icon(modelData)
            title: modelData.name || modelData.address
            subtitle: {
                if (modelData.pairing)
                    return I18n.tr("Memasangkan...");
                if (modelData.connected)
                    return modelData.batteryAvailable ? I18n.tr("Tersambung, baterai %1%", Math.round(modelData.battery * 100)) : I18n.tr("Tersambung");
                return modelData.paired ? I18n.tr("Dipasangkan") : I18n.tr("Tersedia");
            }
            active: modelData.connected
            busy: connecting || modelData.pairing
            onClicked: BluetoothService.activate(modelData)
        }
    }

    StyledText {
        Layout.fillWidth: true
        Layout.topMargin: Appearance.spacing.small
        visible: !BluetoothService.enabled || BluetoothService.all.length === 0
        horizontalAlignment: Text.AlignHCenter
        text: !BluetoothService.available ? I18n.tr("Tidak ada adapter Bluetooth") : !BluetoothService.enabled ? I18n.tr("Bluetooth mati") : I18n.tr("Belum ada perangkat")
        color: Appearance.colors.textDim
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: Appearance.spacing.small
        visible: BluetoothService.enabled

        StyledText {
            Layout.fillWidth: true
            text: BluetoothService.discovering ? I18n.tr("Mencari perangkat...") : I18n.tr("%1 tersambung", BluetoothService.devices.length)
            color: Appearance.colors.textDim
            font.pixelSize: Appearance.font.size.small
        }

        TextButton {
            type: "text"
            icon: BluetoothService.discovering ? "stop" : "search"
            text: BluetoothService.discovering ? I18n.tr("Berhenti") : I18n.tr("Cari")
            onClicked: BluetoothService.setDiscovering(!BluetoothService.discovering)
        }
    }
}
