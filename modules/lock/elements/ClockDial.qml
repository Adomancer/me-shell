import Quickshell
import QtQuick
import qs.components
import qs.services
import qs.utils

// Jam jarum yang seluruhnya dari titik: 60 titik di tepi, jarum jam dan menit, dan detik yang berjalan di tepinya.
Item {
    id: root

    readonly property real radius: width / 2
    readonly property int second: clock.date.getSeconds()
    readonly property real minutes: Time.date.getMinutes()
    readonly property real hours: Time.date.getHours() % 12 + minutes / 60

    implicitWidth: 340
    implicitHeight: 340

    SystemClock {
        id: clock

        precision: SystemClock.Seconds
    }

    component Hand: Item {
        id: hand

        property real angle
        property int count
        property real size

        x: root.radius
        y: root.radius
        rotation: angle

        Repeater {
            model: hand.count

            Rectangle {
                required property int index

                x: -width / 2
                y: -(index + 1.5) * 16 - height / 2
                width: hand.size
                height: hand.size
                radius: hand.size / 2
                color: Appearance.colors.text
            }
        }
    }

    Repeater {
        model: 60

        Item {
            id: tick

            required property int index
            readonly property bool now: index === root.second

            x: root.radius
            y: root.radius
            rotation: index * 6

            StyledRect {
                x: -width / 2
                y: -root.radius + 8 - height / 2
                width: tick.now ? 14 : tick.index % 5 === 0 ? 9 : 5
                height: width
                radius: width / 2
                color: tick.now ? Appearance.colors.primary : Appearance.alpha(Appearance.colors.text, tick.index % 5 === 0 ? 1 : 0.45)
            }
        }
    }

    Hand {
        angle: root.hours * 30
        count: 4
        size: 14
    }

    Hand {
        angle: root.minutes * 6
        count: 7
        size: 10
    }

    Rectangle {
        anchors.centerIn: parent
        width: 16
        height: 16
        radius: 8
        color: Appearance.colors.primary
    }
}
