pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.utils
import "../../../utils/LyricsPoster.js" as Poster

// Lirik di papan stasiun: tiap huruf berputar melewati beberapa huruf lain sebelum berhenti di yang benar. Kata yang
// sudah dinyanyikan menyala.
LyricLine {
    id: root

    readonly property var board: Poster.board(words, align)
    readonly property real gap: 4
    readonly property real cellWidth: (width - 40 - gap * (board.cols - 1)) / board.cols
    readonly property real cellHeight: Math.min(cellWidth * 1.55, (height - 40) / board.rows - gap)
    readonly property string drum: "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"

    spots: []
    // Papannya tidak pernah pergi, hanya hurufnya yang berganti
    function leave(): void {}

    Rectangle {
        anchors.centerIn: parent
        width: parent.width
        height: grid.height + 40
        radius: Appearance.radius.normal
        color: Appearance.alpha(Appearance.colors.background, 0.88)
    }

    Grid {
        id: grid

        anchors.centerIn: parent
        columns: root.board.cols
        spacing: root.gap

        Repeater {
            model: root.board.cols * root.board.rows

            Rectangle {
                id: cell

                required property int index
                readonly property var target: root.board.cells[index] ?? null
                readonly property string glyph: target?.glyph ?? ""
                readonly property bool sung: (target?.word ?? -1) >= 0 && target.word < root.sung
                property string shown: ""
                property int turns: 0
                // 0..1, satu daun jatuh dari atas ke bawah
                property real fall: 1

                width: root.cellWidth
                height: root.cellHeight
                radius: 4
                color: Appearance.colors.surfaceContainerHigh

                onGlyphChanged: {
                    if (glyph === shown && turns === 0)
                        return;
                    // Kolom kanan berhenti belakangan
                    turns = 2 + index % root.board.cols % 5 + index * 7 % 3;
                    spin.start();
                }

                Timer {
                    id: spin

                    interval: 46
                    repeat: true
                    triggeredOnStart: true
                    onTriggered: {
                        cell.turns = Math.max(0, cell.turns - 1);
                        cell.shown = cell.turns === 0 ? cell.glyph : root.drum.charAt(Math.floor(Math.random() * root.drum.length));
                        leaf.restart();
                        if (cell.turns === 0)
                            stop();
                    }
                }

                NumberAnimation {
                    id: leaf

                    target: cell
                    property: "fall"
                    from: 0
                    to: 1
                    duration: cell.turns === 0 ? 130 : 46
                }

                StyledText {
                    anchors.centerIn: parent
                    text: cell.shown
                    textFormat: Text.PlainText
                    color: cell.sung && cell.turns === 0 ? Appearance.colors.primary : Appearance.colors.text
                    font.family: Appearance.font.family.sans
                    font.pixelSize: Math.max(1, root.cellHeight * 0.68)
                    font.weight: Font.Bold
                    font.features: ({})
                }

                // Daunnya menutupi separuh atas, menyempit ke engsel, lalu membuka di separuh bawah
                Rectangle {
                    readonly property real half: cell.height / 2

                    visible: cell.fall < 1
                    width: parent.width
                    radius: cell.radius
                    height: Math.abs(1 - cell.fall * 2) * half
                    y: cell.fall < 0.5 ? half - height : half
                    color: cell.fall < 0.5 ? Qt.lighter(cell.color, 1.25) : Qt.darker(cell.color, 1.15)
                }

                // Engsel
                Rectangle {
                    y: Math.round(cell.height / 2)
                    width: parent.width
                    height: 2
                    color: Appearance.alpha(Appearance.colors.background, 0.8)
                }
            }
        }
    }
}
