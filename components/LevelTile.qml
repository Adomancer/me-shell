import QtQuick
import qs.utils

// Meter level seperti di amplifier: ruas-ruas yang menyala dari bawah sesuai nilai 0..1. Seret ke atas atau bawah,
// klik di ketinggian yang diinginkan, atau scroll. Klik ikonnya untuk aksi kedua (misalnya membisukan).
StyledRect {
    id: root

    property real value: 0
    property string icon: ""
    property string label: ""
    property bool muted: false
    property int digits: 40
    readonly property real shown: Math.max(0, Math.min(1, value))
    readonly property int pad: Appearance.padding.normal + 2

    signal moved(real value)
    signal iconClicked

    implicitHeight: 148
    radius: Appearance.radius.large
    color: Appearance.colors.surfaceContainer

    MaterialIcon {
        x: root.pad
        y: root.pad
        text: root.icon
        fill: 1
        font.pixelSize: 24
        color: root.muted ? Appearance.colors.outline : Appearance.colors.text
    }

    BigNumber {
        id: number

        x: root.pad
        anchors.bottom: name.top
        anchors.bottomMargin: Appearance.spacing.small
        size: root.digits
        text: Math.round(root.shown * 100)
        color: root.muted ? Appearance.colors.outline : Appearance.colors.text
    }

    Caption {
        id: name

        x: root.pad
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.pad - 3
        text: root.label
    }

    Item {
        id: meter

        readonly property int step: 8
        readonly property int count: Math.max(1, Math.floor((height + 3) / step))
        // Yang bukan nol selalu menyalakan setidaknya satu ruas
        readonly property int lit: root.shown > 0 ? Math.max(1, Math.round(root.shown * count)) : 0

        anchors.right: parent.right
        anchors.rightMargin: root.pad
        y: root.pad
        width: Math.round(root.width * 0.34)
        height: root.height - root.pad * 2

        Repeater {
            model: meter.count

            StyledRect {
                required property int index

                y: meter.height - (index + 1) * meter.step + 3
                width: meter.width
                height: meter.step - 3
                radius: 1.5
                color: index >= meter.lit ? Appearance.colors.track : root.muted ? Appearance.colors.outline : Appearance.colors.primary
            }
        }
    }

    MouseArea {
        function update(y: real): void {
            root.moved(Math.max(0, Math.min(1, 1 - (y - root.pad) / (height - root.pad * 2))));
        }

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: event => update(event.y)
        onPositionChanged: event => update(event.y)
        onWheel: event => root.moved(Math.max(0, Math.min(1, root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }

    MouseArea {
        width: 48
        height: 48
        cursorShape: Qt.PointingHandCursor
        onClicked: root.iconClicked()
    }
}
