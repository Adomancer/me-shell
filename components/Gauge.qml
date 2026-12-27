import QtQuick
import qs.utils

// Meter jarum untuk nilai 0..1. Garis skala terakhir berwarna error: daerah penuh.
Item {
    id: root

    property real value: 0
    readonly property real sweep: 116
    readonly property real reach: height - 5
    property real shown: Math.max(0, Math.min(1, value))

    implicitWidth: 112
    implicitHeight: 62

    Behavior on shown {
        Anim {
            duration: Appearance.anim.durations.large
            easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
        }
    }

    // Lengan dari poros ke tepi skala; anaknya digambar di ujung atasnya
    component Arm: Item {
        property real at: 0

        x: root.width / 2 - width / 2
        y: root.height - 5 - height
        width: 2
        height: root.reach
        transformOrigin: Item.Bottom
        rotation: (at - 0.5) * root.sweep
    }

    Repeater {
        model: 11

        Arm {
            id: tick

            required property int index

            at: index / 10

            Rectangle {
                width: 2
                height: tick.index % 5 === 0 ? 10 : 6
                radius: 1
                color: tick.index >= 9 ? Appearance.colors.error : Appearance.colors.outline
                antialiasing: true
            }
        }
    }

    Arm {
        at: root.shown

        Rectangle {
            y: 9
            width: 2
            height: parent.height - 9
            radius: 1
            color: root.value > 0.9 ? Appearance.colors.error : Appearance.colors.primary
            antialiasing: true
        }
    }

    Rectangle {
        x: root.width / 2 - 5
        y: root.height - 10
        width: 10
        height: 10
        radius: 5
        color: Appearance.colors.text
    }
}
