import QtQuick
import qs.components
import qs.services
import qs.utils

// Satu tugas: klik untuk menandai selesai, tombol hapus muncul saat kursor di atasnya.
Item {
    id: root

    required property var task
    property bool removable: true

    implicitHeight: 38

    MaterialIcon {
        id: check

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.task.done ? "check_circle" : "radio_button_unchecked"
        fill: root.task.done ? 1 : 0
        color: root.task.done ? Appearance.colors.primary : Appearance.colors.textDim
    }

    StyledText {
        anchors.left: check.right
        anchors.leftMargin: Appearance.spacing.normal
        anchors.right: parent.right
        anchors.rightMargin: remove.visible ? remove.width : 0
        anchors.verticalCenter: parent.verticalCenter
        text: root.task.text
        color: root.task.done ? Appearance.colors.outline : Appearance.colors.text
        font.strikeout: root.task.done
        elide: Text.ElideRight
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Todo.toggle(root.task.id)
    }

    IconButton {
        id: remove

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.removable && (mouse.containsMouse || hover.hovered)
        icon: "close"
        onClicked: Todo.remove(root.task.id)

        HoverHandler {
            id: hover
        }
    }
}
