import QtQuick
import QtQuick.Layouts
import qs.components
import qs.utils

// Satu baris setting di dalam grup: judul + penjelasan di kiri, kontrol di kanan.
StyledRect {
    id: root

    property string label: ""
    property string description: ""
    default property alias control: slot.data

    Layout.fillWidth: true
    implicitHeight: Math.max(texts.implicitHeight, slot.childrenRect.height) + Appearance.padding.normal * 2

    ColumnLayout {
        id: texts

        anchors.left: parent.left
        anchors.right: slot.left
        anchors.rightMargin: Appearance.spacing.huge
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        StyledText {
            Layout.fillWidth: true
            text: root.label
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.description
            color: Appearance.colors.textDim
            font.pixelSize: Appearance.font.size.smaller
            wrapMode: Text.Wrap
        }
    }

    Item {
        id: slot

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
