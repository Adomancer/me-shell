import QtQuick
import qs.components
import qs.modules.lock.elements
import qs.utils

// Gambar dari file; text = path-nya. "plain" mengikuti bentuk asli gambar, yang lain dipotong.
LockElement {
    id: root

    readonly property bool ready: art.status === Image.Ready
    readonly property real ratio: ready && art.implicitHeight > 0 ? art.implicitWidth / art.implicitHeight : 4 / 3

    visible: ready || editing
    implicitHeight: 240
    implicitWidth: variant === "circle" ? 240 : variant === "plain" ? Math.round(240 * ratio) : 320

    StyledClippingRect {
        anchors.fill: parent
        radius: root.variant === "circle" ? height / 2 : root.variant === "plain" ? 0 : Appearance.radius.large
        color: root.ready ? "transparent" : Appearance.alpha(Appearance.colors.surfaceContainerHigh, 0.75)

        MaterialIcon {
            anchors.centerIn: parent
            visible: !root.ready
            text: root.text && art.status === Image.Error ? "broken_image" : "image"
            color: Appearance.colors.outline
            font.pixelSize: 56
        }

        Image {
            id: art

            anchors.fill: parent
            source: root.text.trim() ? `file://${Paths.expand(root.text.trim())}` : ""
            // Hanya tinggi yang dibatasi, jadi perbandingan aslinya tetap terbaca
            sourceSize.height: 960
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }
}
