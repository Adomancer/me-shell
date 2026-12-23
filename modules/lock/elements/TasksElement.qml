import QtQuick
import qs.components
import qs.services
import qs.utils

// Tugas yang belum selesai. Hanya dibaca: mencentang butuh membuka kunci dulu.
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
            model: root.next.length > 0 ? root.next.map(t => t.text) : ["Tugas pertama", "Tugas kedua"]

            Row {
                id: task

                required property string modelData

                x: root.alignX(width)
                spacing: Appearance.spacing.normal

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 7
                    height: 7
                    radius: 4
                    color: Appearance.colors.textDim
                }

                StyledText {
                    width: Math.min(implicitWidth, 320)
                    text: task.modelData
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                }
            }
        }

        Caption {
            x: root.alignX(width)
            visible: Todo.pending > root.next.length
            text: `${Todo.pending - root.next.length} lagi`
        }
    }
}
