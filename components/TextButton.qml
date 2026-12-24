import QtQuick
import qs.utils

// Tombol pil berlabel (ikon opsional). type: "filled" (aksen), "tonal" (latar tipis),
// "text" (tanpa latar), "quiet" (tanpa latar dan redup, untuk pilihan yang tidak aktif).
StyledRect {
    id: root

    property string text: ""
    property string icon: ""
    property string type: "tonal"
    property bool disabled: false

    readonly property color ink: type === "filled" ? Appearance.colors.primaryText : type === "tonal" ? Appearance.colors.text : type === "quiet" ? Appearance.colors.textDim : Appearance.colors.primary

    signal clicked

    implicitWidth: row.implicitWidth + (type === "text" ? Appearance.padding.normal : Appearance.padding.normal + 4) * 2
    implicitHeight: 34
    radius: height / 2
    color: type === "filled" ? Appearance.colors.primary : type === "tonal" ? Appearance.colors.surfaceContainerHigh : "transparent"
    opacity: disabled ? 0.38 : 1
    scale: layer.pressed ? 0.97 : 1

    Behavior on scale {
        Anim {
            duration: Appearance.anim.durations.small
        }
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Appearance.spacing.small

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            text: root.icon
            font.pixelSize: Appearance.font.size.large - 2
            color: root.ink
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.ink
            font.pixelSize: Appearance.font.size.smaller
            font.weight: Font.Medium
        }
    }

    StateLayer {
        id: layer

        disabled: root.disabled
        color: root.ink
        onClicked: root.clicked()
    }
}
