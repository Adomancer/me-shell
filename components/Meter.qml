import QtQuick
import qs.utils

// Batang tipis untuk nilai 0..1 (pemakaian, progres). Hanya menampilkan; yang bisa digeser: StyledSlider.
StyledRect {
    id: root

    property real value: 0
    property color fillColor: Appearance.colors.text
    property bool animated: true

    implicitWidth: 80
    implicitHeight: 4
    radius: height / 2
    color: Appearance.colors.track

    StyledRect {
        width: root.value > 0 ? Math.max(parent.height, parent.width * Math.min(1, root.value)) : 0
        height: parent.height
        radius: parent.radius
        color: root.fillColor

        Behavior on width {
            enabled: root.animated

            Anim {}
        }
    }
}
