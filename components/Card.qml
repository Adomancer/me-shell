import QtQuick
import QtQuick.Layouts
import qs.utils

// Permukaan yang mengelompokkan isi. Isi disusun vertikal; anak pakai Layout.fillWidth.
StyledRect {
    id: root

    property int pad: Appearance.padding.normal + 4
    default property alias content: body.data
    property alias spacing: body.spacing

    implicitWidth: body.implicitWidth + pad * 2
    implicitHeight: body.implicitHeight + pad * 2
    radius: Appearance.radius.large
    color: Appearance.colors.surfaceContainer

    ColumnLayout {
        id: body

        anchors.fill: parent
        anchors.margins: root.pad
        spacing: Appearance.spacing.normal
    }
}
