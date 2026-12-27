import QtQuick
import qs.utils

// Angka jam balik: tiap angka di kartunya sendiri yang terbelah di tengah, dan hanya kartu yang berubah yang membalik.
// Selain angka (titik dua, AM/PM) tampil sebagai teks biasa.
Row {
    id: root

    property string text: ""
    property int size: Appearance.font.size.large
    property color color: Appearance.colors.text
    property color card: Appearance.colors.surfaceContainerHigh
    readonly property int cardHeight: Math.round(size * 1.42 / 2) * 2

    spacing: Math.max(2, Math.round(size * 0.07))

    Repeater {
        model: root.text.length

        Item {
            id: cell

            required property int index
            readonly property string glyph: root.text.charAt(index)
            readonly property bool digit: glyph >= "0" && glyph <= "9"
            property string now: ""
            property string before: ""
            // 0 = kartu lama, 1 = kartu baru
            property real turn: 1

            implicitWidth: digit ? Math.round(root.size * 0.88) : mark.implicitWidth
            implicitHeight: root.cardHeight

            onGlyphChanged: {
                before = now;
                now = glyph;
                if (before !== "" && glyph !== "")
                    flip.restart();
            }
            Component.onCompleted: now = glyph

            StyledText {
                id: mark

                anchors.centerIn: parent
                visible: !cell.digit
                text: cell.glyph
                color: root.color
                font.pixelSize: root.size
                font.weight: Font.Medium
            }

            // Separuh kartu, atas atau bawah
            component Half: Item {
                id: half

                property bool upper: false
                property string glyph
                property real squash: 1

                y: upper ? 0 : cell.height / 2
                width: cell.width
                height: cell.height / 2
                clip: true
                visible: cell.digit && squash > 0
                transform: Scale {
                    origin.y: half.upper ? half.height : 0
                    yScale: half.squash
                }

                Rectangle {
                    y: half.upper ? 0 : -half.height
                    width: cell.width
                    height: cell.height
                    radius: Math.max(3, Math.round(root.size * 0.18))
                    // Separuh atas sedikit lebih terang, seperti kena cahaya dari atas
                    color: half.upper ? root.card : Qt.darker(root.card, 1.12)

                    StyledText {
                        anchors.centerIn: parent
                        text: half.glyph
                        color: root.color
                        font.pixelSize: root.size
                        font.weight: Font.Medium
                    }
                }
            }

            Half {
                upper: true
                glyph: cell.now
            }

            Half {
                glyph: cell.turn < 1 ? cell.before : cell.now
            }

            Half {
                upper: true
                glyph: cell.before
                squash: Math.max(0, 1 - cell.turn * 2)
            }

            Half {
                glyph: cell.now
                squash: cell.turn < 1 ? Math.max(0, cell.turn * 2 - 1) : 0
            }

            // Belahan kartu
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: cell.digit
                width: parent.width
                height: Math.max(1, Math.round(root.size / 32))
                // Di angka kecil garis penuh terlihat seperti coretan
                color: Appearance.alpha(Appearance.colors.surface, root.size < 32 ? 0.45 : 1)
            }

            NumberAnimation {
                id: flip

                target: cell
                property: "turn"
                from: 0
                to: 1
                duration: Appearance.anim.durations.large
                easing.type: Easing.InOutQuad
            }
        }
    }
}
