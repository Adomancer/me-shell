import QtQuick
import QtQuick.Layouts
import qs.utils

// Permukaan yang mengelompokkan isi. Isi disusun vertikal; anak pakai Layout.fillWidth.
StyledRect {
    id: root

    property int pad: Appearance.padding.normal + 4
    default property alias content: body.data
    property alias spacing: body.spacing
    // Latar terisi dari kiri, 0..1
    property real level: 0
    property color levelColor: Appearance.colors.primary

    implicitWidth: body.implicitWidth + pad * 2
    implicitHeight: body.implicitHeight + pad * 2
    radius: Appearance.radius.large
    color: Appearance.colors.surfaceContainer

    StyledClippingRect {
        anchors.fill: parent
        visible: root.level > 0
        radius: root.radius

        Rectangle {
            width: parent.width * Math.min(1, root.level)
            height: parent.height
            color: Appearance.alpha(root.levelColor, 0.2)

            Behavior on width {
                Anim {
                    duration: Appearance.anim.durations.large
                }
            }
        }
    }

    ColumnLayout {
        id: body

        anchors.fill: parent
        anchors.margins: root.pad
        spacing: Appearance.spacing.normal
    }
}
