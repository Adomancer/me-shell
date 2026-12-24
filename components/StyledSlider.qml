import QtQuick
import qs.utils

// Slider: ikon opsional di kiri (bisa diklik), trek, angka opsional di kanan. Klik, seret, atau scroll.
Item {
    id: root

    property real value: 0
    property string icon: ""
    property bool showValue: false
    // Redup: nilainya sedang tidak berlaku, misalnya saat dibisukan
    property bool muted: false
    // Tinggi trek
    property int thickness: 6
    property real step: 0.05
    // Kirim nilai hanya saat dilepas, misalnya untuk melompat di lagu
    property bool onRelease: false
    // Selama digeser, tampilan mengikuti mouse dulu
    readonly property real shown: drag.pressed ? drag.live : value
    readonly property bool pressed: drag.pressed
    readonly property bool active: drag.containsMouse || drag.pressed

    signal moved(real value)
    signal iconClicked

    implicitWidth: 200
    implicitHeight: 28

    MaterialIcon {
        id: lead

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: root.icon !== ""
        text: root.icon
        color: root.muted ? Appearance.colors.outline : Appearance.colors.text

        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }

    StyledText {
        id: valueText

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showValue
        width: 30
        horizontalAlignment: Text.AlignRight
        text: Math.round(root.shown * 100)
        color: Appearance.colors.textDim
        font.pixelSize: Appearance.font.size.smaller
    }

    Item {
        id: track

        anchors.left: lead.visible ? lead.right : parent.left
        anchors.leftMargin: lead.visible ? Appearance.spacing.normal : 0
        anchors.right: valueText.visible ? valueText.left : parent.right
        anchors.rightMargin: valueText.visible ? Appearance.spacing.small : 0
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height

        Meter {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: root.thickness
            value: root.shown
            animated: false
            fillColor: root.muted ? Appearance.colors.outline : Appearance.colors.primary
        }

        // Pegangan muncul saat kursor di atas slider
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(1, root.shown)) * (parent.width - width)
            width: 14
            height: 14
            radius: 7
            color: Appearance.colors.text
            scale: root.active ? 1 : 0

            Behavior on scale {
                Anim {
                    duration: Appearance.anim.durations.small
                }
            }
        }

        MouseArea {
            id: drag

            property real live: 0

            function update(x: real, last: bool): void {
                live = Math.max(0, Math.min(1, x / width));
                if (!root.onRelease || last)
                    root.moved(live);
            }

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: event => update(event.x, false)
            onPositionChanged: event => {
                if (pressed)
                    update(event.x, false);
            }
            onReleased: event => {
                if (root.onRelease)
                    update(event.x, true);
            }
            onWheel: event => {
                if (!root.onRelease)
                    root.moved(Math.max(0, Math.min(1, root.value + (event.angleDelta.y > 0 ? root.step : -root.step))));
            }
        }
    }
}
