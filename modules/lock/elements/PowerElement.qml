import QtQuick
import qs.components
import qs.services
import qs.utils

// Restart dan matikan butuh dua kali klik.
LockElement {
    id: root

    // "", "reboot", atau "poweroff"
    property string confirm: ""

    function ask(action: string, run: var): void {
        if (confirm === action)
            run();
        else
            confirm = action;
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Timer {
        interval: 3000
        running: root.confirm !== ""
        onTriggered: root.confirm = ""
    }

    Row {
        id: row

        spacing: Appearance.spacing.normal

        IconButton {
            icon: "bedtime"
            onClicked: Session.suspend()
        }

        IconButton {
            visible: root.variant === "all"
            icon: "restart_alt"
            toggled: root.confirm === "reboot"
            onClicked: root.ask("reboot", Session.reboot)
        }

        IconButton {
            icon: "power_settings_new"
            toggled: root.confirm === "poweroff"
            onClicked: root.ask("poweroff", Session.poweroff)
        }
    }

    Caption {
        x: root.alignX(width)
        anchors.top: row.bottom
        visible: root.confirm !== ""
        text: root.confirm === "reboot" ? I18n.tr("Klik sekali lagi untuk restart") : I18n.tr("Klik sekali lagi untuk mematikan")
        color: Appearance.colors.text
    }
}
