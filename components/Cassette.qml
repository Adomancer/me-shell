import QtQuick
import qs.utils

// Kaset dengan cover lagu sebagai labelnya. Gulungan berputar selama `playing`, dan pitanya berpindah dari kiri ke
// kanan sejauh `progress`.
StyledRect {
    id: root

    property string source: ""
    property real progress: 0
    property bool playing: false

    // Jari-jari gulungan dengan sebagian pita; luasnya yang sebanding, bukan jari-jarinya
    function wound(part: real): real {
        const empty = 21;
        const full = 50;
        return Math.sqrt(empty * empty + (full * full - empty * empty) * Math.max(0, Math.min(1, part)));
    }

    implicitWidth: 320
    implicitHeight: 206
    radius: 14
    color: Appearance.colors.surfaceContainerHighest

    component Screw: Rectangle {
        width: 6
        height: 6
        radius: 3
        color: Appearance.colors.surface
    }

    component Reel: Item {
        id: reel

        property real part: 0

        Rectangle {
            anchors.centerIn: parent
            width: root.wound(reel.part) * 2
            height: width
            radius: width / 2
            color: Appearance.colors.shadow
            border.width: 1
            border.color: Appearance.alpha("#ffffff", 0.14)
        }

        Rectangle {
            id: hub

            anchors.centerIn: parent
            width: 32
            height: 32
            radius: 16
            color: "#ece7df"

            Rectangle {
                anchors.centerIn: parent
                width: 20
                height: 20
                radius: 10
                color: "#1b1a19"
            }

            Repeater {
                model: 6

                Item {
                    required property int index

                    anchors.centerIn: parent
                    width: 3
                    height: 22
                    rotation: index * 60

                    Rectangle {
                        width: 3
                        height: 6
                        color: hub.color
                        antialiasing: true
                    }
                }
            }

            RotationAnimation on rotation {
                running: root.visible
                paused: running && !root.playing
                from: 0
                to: 360
                duration: 4000
                loops: Animation.Infinite
            }
        }
    }

    CoverArt {
        id: label

        x: 16
        y: 16
        width: parent.width - 32
        height: 136
        radius: 8
        source: root.source

        // Jendela tempat pitanya terlihat
        StyledClippingRect {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 40
            width: 196
            height: 56
            radius: 28
            color: "#2b2927"

            Reel {
                x: 40
                y: 28
                part: 1 - root.progress
            }

            Reel {
                x: 156
                y: 28
                part: root.progress
            }
        }
    }

    // Bagian bawah yang menonjol, dengan lubang untuk poros pemutar
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: 204
        height: 40
        topLeftRadius: 10
        topRightRadius: 10
        color: Appearance.colors.surfaceContainerHigh

        Row {
            anchors.centerIn: parent
            spacing: 26

            Repeater {
                model: [10, 14, 14, 10]

                Rectangle {
                    required property int modelData

                    anchors.verticalCenter: parent?.verticalCenter
                    width: modelData
                    height: modelData
                    radius: modelData / 2
                    color: Appearance.colors.surface
                }
            }
        }
    }

    Screw {
        x: 5
        y: 5
    }

    Screw {
        x: root.width - 11
        y: 5
    }

    Screw {
        x: 5
        y: root.height - 11
    }

    Screw {
        x: root.width - 11
        y: root.height - 11
    }
}
