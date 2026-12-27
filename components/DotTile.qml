import QtQuick
import qs.utils

// Bidang yang terisi titik berjarak `cell`, digambar sebagai satu gambar berulang. Dipakai untuk ratusan titik yang
// berubah tiap frame; satu Rectangle per titik terlalu berat. Lebar dan tingginya sebaiknya kelipatan cell.
Item {
    id: root

    property real cell: 12
    property real dot: cell * 0.62
    property color color: Appearance.colors.text
    // Digambar lebih besar lalu dikecilkan, supaya tetap tajam saat widgetnya dibesarkan
    readonly property int density: 2
    readonly property string rgb: `rgb(${Math.round(color.r * 255)},${Math.round(color.g * 255)},${Math.round(color.b * 255)})`

    Image {
        width: root.width * root.density
        height: root.height * root.density
        scale: 1 / root.density
        transformOrigin: Item.TopLeft
        fillMode: Image.Tile
        horizontalAlignment: Image.AlignLeft
        verticalAlignment: Image.AlignTop
        sourceSize: Qt.size(root.cell * root.density, root.cell * root.density)
        source: `data:image/svg+xml;utf8,<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><circle cx="50" cy="50" r="${50 * root.dot / root.cell}" fill="${root.rgb}" fill-opacity="${root.color.a}"/></svg>`
    }
}
