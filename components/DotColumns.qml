import QtQuick
import qs.utils

// Visualizer dot-matrix: tiap kolom = tumpukan titik, yang menyala sesuai level (0..1) dari bawah.
// Tanpa animasi per kolom: cava sudah menghaluskan, dan titik toh hanya menyala per baris.
Item {
    id: root

    // Nilai 0..1 per kolom
    property var values: []
    property int columns: 32
    property int rows: 10
    property color onColor: Appearance.colors.primary
    // Kolom setelah bagian ini (0..1) memakai restColor; dipakai untuk posisi lagu
    property real progress: 1
    property color restColor: Appearance.colors.outline
    // Tumbuh dari tengah ke atas dan bawah, bukan dari dasar
    property bool mirror: false
    // Titik mati ikut digambar redup (false = hanya titik menyala)
    property bool showOff: true
    property color offColor: Appearance.colors.track
    readonly property real cellW: width / columns
    readonly property real cellH: height / rows
    readonly property real dot: Math.max(2, Math.min(cellW, cellH) * 0.62)

    Repeater {
        model: root.columns

        Item {
            id: column

            required property int index
            readonly property int lit: Math.round(Math.max(0, Math.min(1, root.values[index] ?? 0)) * root.rows)
            readonly property color tint: (index + 0.5) / root.columns <= root.progress ? root.onColor : root.restColor

            x: index * root.cellW
            width: root.cellW
            height: root.height

            Repeater {
                model: root.rows

                Rectangle {
                    required property int index
                    readonly property bool on: root.mirror ? Math.abs(index - (root.rows - 1) / 2) < column.lit / 2 : index < column.lit

                    x: (column.width - width) / 2
                    y: root.height - (index + 1) * root.cellH + (root.cellH - height) / 2
                    width: root.dot
                    height: root.dot
                    radius: width / 2
                    visible: on || root.showOff
                    color: on ? column.tint : root.offColor
                }
            }
        }
    }
}
