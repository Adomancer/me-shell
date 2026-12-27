import QtQuick
import QtQuick.Layouts
import qs.utils

// Tombol tape deck berlabel: menonjol saat mati, tetap tertekan dan terisi aksen saat menyala.
ColumnLayout {
    id: root

    property string icon
    property string label
    property bool on: false
    readonly property int travel: 5

    signal clicked

    spacing: Appearance.spacing.small

    Item {
        Layout.fillWidth: true
        implicitHeight: 48

        // Sisi depan tombol; tertutup saat tombolnya turun
        StyledRect {
            y: root.travel
            width: parent.width
            height: parent.height - root.travel
            radius: 8
            color: Appearance.colors.surfaceContainer
        }

        StyledRect {
            id: cap

            readonly property bool down: root.on || layer.pressed

            y: down ? root.travel : 0
            width: parent.width
            height: parent.height - root.travel
            radius: 8
            color: root.on ? Appearance.colors.primary : Appearance.colors.surfaceContainerHighest

            Behavior on y {
                Anim {
                    duration: Appearance.anim.durations.small
                }
            }

            MaterialIcon {
                anchors.centerIn: parent
                text: root.icon
                fill: root.on ? 1 : 0
                font.pixelSize: 22
                color: root.on ? Appearance.colors.primaryText : Appearance.colors.text
            }

            StateLayer {
                id: layer

                color: root.on ? Appearance.colors.primaryText : Appearance.colors.text
                onClicked: root.clicked()
            }
        }
    }

    Caption {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: root.label
        color: root.on ? Appearance.colors.text : Appearance.colors.textDim
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }
}
