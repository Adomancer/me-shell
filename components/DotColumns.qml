import QtQuick
import qs.utils
import "../utils/Spectrum.js" as Spectrum

// Visualizer dot-matrix: tiap kolom = tumpukan titik, yang menyala sesuai level (0..1) dari bawah.
// Jarak titiknya sama ke samping dan ke atas; jumlah kolom dan baris mengikuti ukurannya.
Item {
    id: root

    // Spektrum 0..1, berapa pun panjangnya; disesuaikan ke jumlah kolom
    property var values: []
    property int cell: 10
    property color onColor: Appearance.colors.primary
    // Kolom setelah bagian ini (0..1) memakai restColor; dipakai untuk posisi lagu
    property real progress: 1
    property color restColor: Appearance.colors.outline
    // Tumbuh dari tengah ke atas dan bawah, bukan dari dasar
    property bool mirror: false
    // Satu titik di puncak tiap kolom yang jatuh menyusul levelnya
    property bool peaks: false
    property color peakColor: Appearance.colors.text

    readonly property int columns: Math.max(1, Math.floor(width / cell))
    // Baris ke satu arah tumbuh
    readonly property int rows: Math.max(1, Math.floor(height / cell / (mirror ? 2 : 1)))
    readonly property real base: mirror ? Math.round(height / 2) : height
    readonly property var levels: Spectrum.resample(values, columns)
    property var falling: null

    onLevelsChanged: {
        if (peaks)
            falling = levels.length > 0 ? Spectrum.fall(falling, levels, 0.0006) : null;
    }

    Repeater {
        model: root.columns

        Item {
            id: column

            required property int index
            readonly property int lit: Spectrum.lit(root.levels[index], root.rows)
            readonly property int peak: Spectrum.lit(root.falling?.peaks[index], root.rows)

            x: (root.width - root.columns * root.cell) / 2 + index * root.cell
            y: root.base

            DotTile {
                y: -column.lit * root.cell
                width: root.cell
                height: column.lit * root.cell * (root.mirror ? 2 : 1)
                visible: column.lit > 0
                cell: root.cell
                color: (column.index + 0.5) / root.columns <= root.progress ? root.onColor : root.restColor
            }

            DotTile {
                y: -column.peak * root.cell
                width: root.cell
                height: root.cell
                visible: root.peaks && column.peak > column.lit
                cell: root.cell
                color: root.peakColor
            }

            DotTile {
                y: (column.peak - 1) * root.cell
                width: root.cell
                height: root.cell
                visible: root.mirror && root.peaks && column.peak > column.lit
                cell: root.cell
                color: root.peakColor
            }
        }
    }
}
