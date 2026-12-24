import QtQuick
import qs.utils
import "../utils/LyricsText.js" as LyricsText

// Satu baris lirik. Kalau waktu per katanya ada (words) dan barisnya aktif, warna menyapu kata yang sedang dinyanyikan.
// Tanpa itu, seluruh baris berwarna sama. Baris yang kepanjangan dibungkus, atau digeser mengikuti kata kalau rows = 1.
Item {
    id: root

    property string text: ""
    property var words: null
    property bool active: false
    // Fungsi yang mengembalikan posisi lagu dalam detik; hanya dibaca selama running
    property var clock: () => 0
    property bool running: false
    property int rows: 2
    property int align: Text.AlignLeft
    property int pixelSize: Appearance.font.size.larger
    property int weight: Font.Normal
    property color color: Appearance.colors.text
    // Kata yang belum dinyanyikan
    property color restColor: Appearance.colors.outline

    readonly property bool sweeping: active && (words?.length ?? 0) > 0
    // Diperbarui ~30 kali per detik, hanya untuk baris yang sedang disapu
    property real now: 0
    readonly property real leading: Math.ceil(metrics.height)

    // Letak setiap kata: { x, row, width }, dan lebar tiap baris
    readonly property var spots: {
        if (!sweeping)
            return {
                words: [],
                widths: []
            };
        const out = [];
        const widths = [0];
        let x = 0;
        for (const w of words) {
            const advance = metrics.advanceWidth(w.text);
            const bare = metrics.advanceWidth(w.text.replace(/\s+$/, ""));
            if (rows > 1 && x > 0 && x + bare > width + 1) {
                x = 0;
                widths.push(0);
            }
            out.push({
                x,
                row: widths.length - 1,
                width: advance
            });
            widths[widths.length - 1] = x + bare;
            x += advance;
        }
        return {
            words: out,
            widths
        };
    }
    // rows = 1: geser supaya kata yang sedang dinyanyikan tetap terlihat
    readonly property real shift: {
        const total = spots.widths[0] ?? 0;
        if (!sweeping || rows > 1 || total <= width)
            return 0;
        const i = Math.max(0, LyricsText.indexAt(words, now));
        return Math.max(0, Math.min(total - width, spots.words[i].x - width * 0.35));
    }

    function indent(row: int): real {
        const free = Math.max(0, width - (spots.widths[row] ?? 0));
        return align === Text.AlignHCenter ? free / 2 : align === Text.AlignRight ? free : 0;
    }

    implicitWidth: label.implicitWidth
    implicitHeight: sweeping ? leading * spots.widths.length : label.implicitHeight
    clip: sweeping && rows === 1

    onSweepingChanged: now = clock()

    Timer {
        interval: 33
        repeat: true
        triggeredOnStart: true
        running: root.sweeping && root.running && root.visible
        onTriggered: root.now = root.clock()
    }

    FontMetrics {
        id: metrics

        font: label.font
    }

    StyledText {
        id: label

        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.sweeping
        text: root.text
        textFormat: Text.PlainText
        color: root.active ? root.color : root.restColor
        font.pixelSize: root.pixelSize
        font.weight: root.weight
        horizontalAlignment: root.align
        wrapMode: root.rows > 1 ? Text.Wrap : Text.NoWrap
        maximumLineCount: root.rows
        elide: Text.ElideRight
    }

    Item {
        x: -root.shift
        y: (parent.height - height) / 2
        height: root.leading * root.spots.widths.length

        Behavior on x {
            enabled: root.sweeping

            Anim {
                duration: Appearance.anim.durations.large
            }
        }

        Repeater {
            model: root.sweeping ? root.words : []

            Item {
                id: word

                required property var modelData
                required property int index
                readonly property var spot: root.spots.words[index] ?? null

                x: spot ? root.indent(spot.row) + spot.x : 0
                y: spot ? spot.row * root.leading : 0
                width: spot?.width ?? 0
                height: root.leading

                StyledText {
                    text: word.modelData.text
                    textFormat: Text.PlainText
                    color: root.restColor
                    font: label.font
                }

                Item {
                    width: Math.ceil(word.width * LyricsText.sung(word.modelData, root.now))
                    height: parent.height
                    visible: width > 0
                    clip: true

                    StyledText {
                        text: word.modelData.text
                        textFormat: Text.PlainText
                        color: root.color
                        font: label.font
                    }
                }
            }
        }
    }
}
