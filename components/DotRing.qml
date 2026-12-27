import QtQuick
import qs.utils
import "../utils/Spectrum.js" as Spectrum

// Spektrum melingkar: jari-jari titik yang tumbuh ke luar, bass di bawah dan nada tinggi di atas, sama di kiri dan kanan.
// Titik terdalam selalu ada dan menunjukkan posisi lagu searah jarum jam.
Item {
    id: root

    property var values: []
    property int spokes: 96
    property int rows: 7
    property int cell: 9
    // Jari-jari lubang di tengah, tempat cover
    property real inner: 124
    property real progress: 1
    property color onColor: Appearance.colors.primary
    property color restColor: Appearance.colors.text
    readonly property var levels: Spectrum.resample(values, spokes / 2)

    implicitWidth: (inner + rows * cell) * 2
    implicitHeight: implicitWidth

    Repeater {
        model: root.spokes

        Item {
            id: spoke

            required property int index
            readonly property int half: root.spokes / 2
            readonly property int band: index < half ? half - 1 - index : index - half
            readonly property int lit: 1 + Spectrum.lit(root.levels[band], root.rows - 1)

            x: root.width / 2
            y: root.height / 2
            rotation: (index + 0.5) * 360 / root.spokes

            DotTile {
                x: -root.cell / 2
                y: -root.inner - height
                width: root.cell
                height: spoke.lit * root.cell
                cell: root.cell
                color: (spoke.index + 0.5) / root.spokes <= root.progress ? root.onColor : root.restColor
            }
        }
    }
}
