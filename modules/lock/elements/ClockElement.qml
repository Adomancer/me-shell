import Quickshell
import QtQuick
import qs.components
import qs.services
import qs.utils
import "../../../utils/Matrix.js" as Matrix

// Jam dot-matrix. "stack" = jam di atas menit, "seconds" = barisan 60 titik di bawahnya.
LockElement {
    id: root

    readonly property int pitch: 18
    readonly property bool stacked: variant === "stack"
    readonly property bool half: /ap/i.test(Config.clockFormat)

    implicitWidth: Math.max(first.implicitWidth, second.implicitWidth)
    implicitHeight: first.implicitHeight + (stacked ? second.implicitHeight + pitch * 2 : 0) + (dots.visible ? dots.height + pitch * 1.5 : 0)

    MatrixDisplay {
        id: first

        x: root.alignX(width)
        pitch: root.pitch
        // "AP" tidak ikut: jam besar cukup angkanya
        frame: Matrix.text(Qt.formatDateTime(Time.date, root.half ? "h:mm AP" : "hh:mm").split(" ")[0].split(":").slice(0, root.stacked ? 1 : 2).join(":"))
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
