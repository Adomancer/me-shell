import QtQuick
import qs.utils

// Angka besar yang kotaknya dipangkas ke tinggi angkanya, supaya rata dengan isi di sebelahnya.
Item {
    id: root

    property alias text: label.text
    property int size: 88
    property int weight: Font.Medium
    property real spacing: -size * 0.04
    property alias color: label.color

    implicitWidth: label.implicitWidth
    implicitHeight: metrics.tightBoundingRect.height

    StyledText {
        id: label

        y: -baselineOffset - metrics.tightBoundingRect.y
        font.pixelSize: root.size
        font.weight: root.weight
        font.letterSpacing: root.spacing
    }

    TextMetrics {
        id: metrics

        font: label.font
        text: "0"
    }
}
