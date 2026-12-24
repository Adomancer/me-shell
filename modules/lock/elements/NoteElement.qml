import QtQuick
import qs.components
import qs.utils

// Teks bebas dari editor, misalnya nomor yang bisa dihubungi kalau laptopnya hilang.
LockElement {
    id: root

    visible: text !== "" || editing
    implicitWidth: label.width
    implicitHeight: label.implicitHeight

    StyledText {
        id: label

        width: Math.min(implicitWidth, 560)
        text: root.text || I18n.tr("Catatan kosong")
        textFormat: Text.PlainText
        font.pixelSize: Appearance.font.size.larger
        horizontalAlignment: root.textAlign
        wrapMode: Text.Wrap
        maximumLineCount: 4
        elide: Text.ElideRight
    }
}
