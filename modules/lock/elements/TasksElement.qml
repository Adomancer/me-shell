import QtQuick
import qs.components
import qs.services
import qs.utils

// Tugas yang belum selesai. Di desktop bisa dicentang; di lockscreen hanya dibaca.
LockElement {
    id: root

    readonly property var next: Todo.items.filter(t => !t.done).slice(0, 5)

    visible: next.length > 0 || editing
    implicitWidth: col.implicitWidth
    implicitHeight: col.implicitHeight

    Column {
        id: col

        spacing: Appearance.spacing.normal

        Repeater {
            model: root.next.length > 0 ? root.next : [
                {
                    text: I18n.tr("Tugas pertama")
                },
                {
                    text: I18n.tr("Tugas kedua")
                }
            ]

            Row {
                id: task

                required property var modelData

                // Kotak centang selalu berjajar lurus
                x: root.interactive ? 0 : root.alignX(width)
                spacing: Appearance.spacing.normal

                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.interactive
                    icon: "radio_button_unchecked"
                    padding: 2
                    disabled: task.modelData.id === undefined
                    onClicked: Todo.toggle(task.modelData.id)
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !root.interactive
                    width: 7
                    height: 7
                    radius: 4
                    color: Appearance.colors.textDim
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 320)
                    text: task.modelData.text
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                }
            }
        }

        Caption {
            x: root.alignX(width)
            visible: Todo.pending > root.next.length
            text: I18n.tr("%1 lagi", Todo.pending - root.next.length)
        }
    }
}
