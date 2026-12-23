import QtQuick
import qs.utils

// Lapisan hover/tekan. Taruh sebagai anak terakhir item yang bisa diklik.
MouseArea {
    id: root

    property bool disabled: false
    property color color: Appearance.colors.text
    property real radius: parent?.radius ?? 0

    anchors.fill: parent
    enabled: !disabled
    hoverEnabled: true
    cursorShape: disabled ? Qt.ArrowCursor : Qt.PointingHandCursor

    StyledRect {
        anchors.fill: parent
        radius: root.radius
        color: Appearance.alpha(root.color, root.disabled ? 0 : root.pressed ? 0.14 : root.containsMouse ? 0.08 : 0)
    }
}
