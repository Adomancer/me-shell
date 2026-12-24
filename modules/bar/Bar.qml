import QtQuick
import qs.components
import qs.services
import qs.utils

// Isi bar: workspace di kiri, jam di tengah, tray dan status di kanan. Latarnya digambar oleh Frame di Drawers.
Item {
    id: root

    // Window induk, dibutuhkan untuk membuka menu tray
    property var window
    // Monitor ini sedang fokus; hanya jamnya yang menampilkan volume, lagu baru, dst.
    property bool focused: true
    readonly property bool clockHovered: clock.hovered
    readonly property int margin: Appearance.frame.thickness + Appearance.spacing.normal

    implicitHeight: Config.barHeight

    Workspaces {
        anchors.left: parent.left
        anchors.leftMargin: root.margin
        anchors.verticalCenter: parent.verticalCenter
    }

    Clock {
        id: clock

        anchors.centerIn: parent
        focused: root.focused
    }

    Activity {
        anchors.left: clock.right
        anchors.leftMargin: Appearance.spacing.small
        anchors.verticalCenter: parent.verticalCenter
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: root.margin - Appearance.padding.small
        anchors.verticalCenter: parent.verticalCenter
        spacing: Appearance.spacing.normal

        Tray {
            anchors.verticalCenter: parent.verticalCenter
            visible: Config.barShowTray && count > 0
            window: root.window
        }

        Status {
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
