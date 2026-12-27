import QtQuick
import QtQuick.Effects
import qs.utils

// Gambar sebagai latar isi panel: bersudut bulat, bisa diburamkan, dan ditutup warna permukaan supaya teks terbaca.
StyledClippingRect {
    id: root

    property string source: ""
    property real blur: 0
    // Seberapa tebal warna permukaan di atas gambarnya, 0..1: di kedua tepi (tempat teks) dan di tengah
    property real shade: 0.72
    property real middle: shade
    readonly property bool ready: img.status === Image.Ready

    radius: Appearance.radius.large
    color: Appearance.colors.surfaceContainer

    Image {
        id: img

        anchors.fill: parent
        source: root.source
        // Yang buram cukup didekode kecil
        sourceSize: root.blur > 0 ? Qt.size(240, 240) : Qt.size(root.width, root.height)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: root.blur === 0
    }

    MultiEffect {
        anchors.fill: parent
        visible: root.blur > 0 && root.ready
        source: img
        blurEnabled: true
        blur: root.blur
        blurMax: 64
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        visible: root.ready
        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: Appearance.alpha(Appearance.colors.surface, root.shade)
            }
            GradientStop {
                position: 0.46
                color: Appearance.alpha(Appearance.colors.surface, root.shade)
            }
            GradientStop {
                position: 0.62
                color: Appearance.alpha(Appearance.colors.surface, root.middle)
            }
            GradientStop {
                position: 0.78
                color: Appearance.alpha(Appearance.colors.surface, root.shade)
            }
            GradientStop {
                position: 1
                color: Appearance.alpha(Appearance.colors.surface, root.shade)
            }
        }
    }
}
