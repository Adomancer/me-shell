import QtQuick
import qs.utils

// Tombol ikon bulat. type: "text" (tanpa latar), "tonal" (latar tipis), "filled" (aksen saat toggled,
// khusus satu aksi utama per permukaan). toggled = aktif.
StyledRect {
    id: root

    property string icon
    property bool toggled: false
    property string type: "text"
    property int size: Appearance.font.size.large
    property int padding: Appearance.padding.small
    property bool disabled: false

    readonly property bool solid: toggled && type === "filled"
    readonly property color ink: solid ? Appearance.colors.primaryText : toggled ? Appearance.colors.primary : type === "text" ? Appearance.colors.textDim : Appearance.colors.text

    signal clicked

    // Selalu bulat sempurna: sisi = ukuran ikon terbesar + padding
    implicitWidth: Math.max(label.implicitWidth, label.implicitHeight) + padding * 2
    implicitHeight: implicitWidth
    radius: height / 2
    color: solid ? Appearance.colors.primary : type === "text" ? "transparent" : Appearance.colors.surfaceContainerHigh
    opacity: disabled ? 0.38 : 1
    scale: layer.pressed ? 0.94 : 1

    Behavior on scale {
        Anim {
            duration: Appearance.anim.durations.small
        }
    }

    MaterialIcon {
        id: label

        anchors.centerIn: parent
        text: root.icon
        font.pixelSize: root.size
        fill: root.toggled ? 1 : 0
        color: root.ink
    }

    StateLayer {
        id: layer

        disabled: root.disabled
        color: root.ink
        onClicked: root.clicked()
    }
}
