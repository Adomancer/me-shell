import QtQuick
import qs.utils

// Switch pil kecil: mati = pil redup, nyala = pil aksen.
Item {
    id: root

    property bool checked: false

    signal toggled(bool value)

    implicitWidth: 42
    implicitHeight: 24

    StyledRect {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Appearance.colors.primary : Appearance.colors.track

        StyledRect {
            id: dot

            readonly property int size: 16

            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - size - (parent.height - size) / 2 : (parent.height - size) / 2
            width: size
            height: size
            radius: size / 2
            color: root.checked ? Appearance.colors.primaryText : Appearance.colors.textDim

            Behavior on x {
                Anim {
                    duration: Appearance.anim.durations.small
                    easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                }
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
