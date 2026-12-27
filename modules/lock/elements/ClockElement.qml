import Quickshell
import QtQuick
import qs.components
import qs.services
import qs.utils
import "../../../utils/Matrix.js" as Matrix

// Jam dot-matrix. "stack" = jam di atas menit, "seconds" = barisan 60 titik di bawahnya, "board" = papan dengan titik
// padam di sekelilingnya. Dua lainnya bukan dot-matrix: "dial" = jam jarum dari titik, "type" = angka besar.
LockElement {
    id: root

    readonly property int pitch: 18
    readonly property bool stacked: variant === "stack"
    readonly property bool half: /ap/i.test(Config.clockFormat)
    readonly property bool board: variant === "board"
    readonly property bool matrix: variant !== "dial" && variant !== "type"
    // "AP" tidak ikut: jam besar cukup angkanya
    readonly property string time: Qt.formatDateTime(Time.date, half ? "h:mm AP" : "hh:mm").split(" ")[0]

    implicitWidth: !matrix ? face.implicitWidth : board ? panel.width : Math.max(first.implicitWidth, second.implicitWidth)
    implicitHeight: !matrix ? face.implicitHeight : board ? panel.height : first.implicitHeight + (stacked ? second.implicitHeight + pitch * 2 : 0) + (dots.visible ? dots.height + pitch * 1.5 : 0)

    Loader {
        id: face

        active: !root.matrix
        sourceComponent: root.variant === "dial" ? dial : type
    }

    Component {
        id: dial

        ClockDial {}
    }

    Component {
        id: type

        BigNumber {
            text: root.time
            size: 208
            weight: Font.Bold
            spacing: -4
        }
    }

    // Papan: satu kolom kosong di kiri-kanan dan satu baris di atas-bawah angkanya
    DotTile {
        id: panel

        visible: root.board
        cell: root.pitch
        dot: first.dot
        color: Appearance.alpha(Appearance.colors.text, 0.13)
        width: (first.toW + 2) * cell
        height: 9 * cell
    }

    MatrixDisplay {
        id: first

        visible: root.matrix
        x: root.board ? root.pitch + (root.pitch - dot) / 2 : root.alignX(width)
        y: root.board ? root.pitch + (root.pitch - dot) / 2 : 0
        pitch: root.pitch
        frame: Matrix.text(root.time.split(":").slice(0, root.stacked ? 1 : 2).join(":"))
    }

    MatrixDisplay {
        id: second

        x: root.alignX(width)
        y: first.height + root.pitch * 2
        visible: root.stacked
        pitch: root.pitch
        frame: Matrix.text(root.stacked ? Qt.formatDateTime(Time.date, "mm") : "")
    }

    Row {
        id: dots

        readonly property real step: first.implicitWidth / 60

        anchors.bottom: parent.bottom
        visible: root.variant === "seconds"

        Repeater {
            model: dots.visible ? 60 : 0

            Item {
                id: slot

                required property int index
                readonly property int now: seconds.date.getSeconds()

                width: dots.step
                height: 8

                StyledRect {
                    anchors.centerIn: parent
                    width: slot.index === slot.now ? 6 : 4
                    height: width
                    radius: width / 2
                    color: slot.index === slot.now ? Appearance.colors.primary : slot.index < slot.now ? Appearance.colors.text : Appearance.alpha(Appearance.colors.text, 0.25)
                }
            }
        }
    }

    SystemClock {
        id: seconds

        enabled: dots.visible
        precision: SystemClock.Seconds
    }
}
