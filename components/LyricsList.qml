import QtQuick
import qs.services
import qs.utils

// Daftar lirik dengan baris yang sedang dinyanyikan di tengah; klik baris untuk melompat ke sana.
ListView {
    id: root

    // Ganjil, supaya ada yang tepat di tengah
    property int rows: 5
    property int align: Text.AlignLeft
    property int pixelSize: Appearance.font.size.larger
    property color restColor: Appearance.colors.outline
    // Baris penuh, supaya tidak ada yang terpotong
    readonly property int rowHeight: Math.floor(height / rows)

    clip: true
    interactive: false
    model: Lyrics.lines
    highlightRangeMode: ListView.StrictlyEnforceRange
    preferredHighlightBegin: (height - rowHeight) / 2
    preferredHighlightEnd: (height + rowHeight) / 2
    highlightMoveDuration: jump ? 0 : Appearance.anim.durations.large
    // Langsung di tempatnya, tanpa menggulir: saat baru dibuka, dan saat lirik per kata menggantikan yang per baris
    property bool jump: true

    // Bukan binding: ListView dengan StrictlyEnforceRange juga menulis currentIndex sendiri, dan itu memutus binding
    function follow(): void {
        currentIndex = Math.max(0, Lyrics.index);
    }

    function place(): void {
        jump = true;
        follow();
        settled.restart();
    }

    onModelChanged: Qt.callLater(place)
    onHeightChanged: Qt.callLater(place)
    Component.onCompleted: Qt.callLater(place)

    Connections {
        target: Lyrics

        function onIndexChanged(): void {
            root.follow();
        }
    }

    Timer {
        id: settled

        interval: 50
        onTriggered: root.jump = false
    }

    delegate: KaraokeText {
        id: line

        required property var modelData
        required property int index

        width: ListView.view.width
        height: root.rowHeight
        rows: 1
        align: root.align
        pixelSize: root.pixelSize
        restColor: root.restColor
        text: modelData.text || "♪"
        words: modelData.words ?? null
        active: index === Lyrics.index
        weight: active ? Font.Medium : Font.Normal
        clock: Lyrics.clock
        running: Media.playing

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Lyrics.seek(line.index)
        }
    }
}
