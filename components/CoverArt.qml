import QtQuick
import qs.utils

// Cover lagu; ikon musik kalau lagunya tidak punya gambar.
StyledClippingRect {
    id: root

    property string source

    radius: Appearance.radius.normal
    color: Appearance.colors.surfaceContainerHigh

    MaterialIcon {
        anchors.centerIn: parent
        visible: art.status !== Image.Ready
        text: "music_note"
        color: Appearance.colors.outline
        font.pixelSize: Math.round(Math.min(root.width, root.height) * 0.4)
    }

    Image {
        id: art

        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.width * 2, root.height * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}
