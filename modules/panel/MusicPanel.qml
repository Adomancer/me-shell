import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

// Musik: cover, judul, lirik, visualizer yang ikut menunjukkan posisi lagu, dan kontrol.
// Tanpa lirik, visualizer memakai seluruh tempatnya.
Item {
    id: root

    property bool shown: false
    readonly property var player: Media.active
    readonly property bool visualize: shown && player !== null
    readonly property bool hasLyrics: Lyrics.available || Lyrics.plain.length > 0
    property bool usingCava: false

    // Lirik dan cava hanya jalan selama panel ini terlihat
    onShownChanged: Lyrics.users += shown ? 1 : -1
    onVisualizeChanged: syncCava()
    Component.onDestruction: {
        if (shown)
            Lyrics.users--;
        if (usingCava)
            Cava.users--;
    }

    function syncCava(): void {
        if (visualize === usingCava)
            return;
        usingCava = visualize;
        Cava.users += visualize ? 1 : -1;
    }

    implicitWidth: player ? 740 : 360
    implicitHeight: player ? 320 : 120

    // Tanpa pemutar
    ColumnLayout {
        anchors.centerIn: parent
        visible: root.player === null
        spacing: 2

        Heading {
            Layout.alignment: Qt.AlignHCenter
            text: "Tidak ada yang diputar"
        }

        Caption {
            Layout.alignment: Qt.AlignHCenter
            text: "Putar lagu di aplikasi mana saja"
        }
    }

    CoverArt {
        id: cover

        visible: root.player !== null
        width: 320
        height: 320
        radius: Appearance.radius.large
        source: root.player?.trackArtUrl ?? ""
    }

    ColumnLayout {
        anchors.left: cover.right
        anchors.leftMargin: Appearance.spacing.huge
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        visible: root.player !== null
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            text: root.player?.trackTitle || "Tanpa judul"
            font.pixelSize: Appearance.font.size.large
            font.weight: Font.Medium
            elide: Text.ElideRight
        }

        StyledText {
            Layout.fillWidth: true
            text: root.player?.trackArtist || root.player?.identity || ""
            color: Appearance.colors.textDim
            elide: Text.ElideRight
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Appearance.spacing.normal
            Layout.bottomMargin: Appearance.spacing.small

            DotColumns {
                id: wave

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: !Config.cavaEnabled || !Cava.available ? 0 : root.hasLyrics ? 44 : parent.height
                visible: height > 0
                columns: Cava.bars
                rows: root.hasLyrics ? 4 : 12
                showOff: false
                progress: Media.length > 0 ? Media.progress : 1
                values: root.usingCava && Media.playing ? Cava.values : []
            }

            HoverHandler {
                id: hover
            }

            // Baris yang sedang dinyanyikan di tengah; klik baris untuk melompat ke sana
            ListView {
                id: lyrics

                // Lima baris penuh, supaya tidak ada yang terpotong
                readonly property int rowHeight: Math.floor(height / 5)

                anchors.fill: parent
                anchors.bottomMargin: wave.height + Appearance.spacing.small
                visible: Lyrics.available
                clip: true
                interactive: false
                model: Lyrics.lines
                currentIndex: Math.max(0, Lyrics.index)
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: (height - rowHeight) / 2
                preferredHighlightEnd: (height + rowHeight) / 2
                highlightMoveDuration: Appearance.anim.durations.large

                delegate: StyledText {
                    id: line

                    required property var modelData
                    required property int index
                    readonly property bool active: index === Lyrics.index

                    width: ListView.view.width
                    height: lyrics.rowHeight
                    verticalAlignment: Text.AlignVCenter
                    text: modelData.text || "♪"
                    color: active ? Appearance.colors.text : Appearance.colors.outline
                    font.pixelSize: Appearance.font.size.larger
                    font.weight: active ? Font.Medium : Font.Normal
                    elide: Text.ElideRight

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Lyrics.seek(line.index)
                    }
                }
            }

            // Lirik tanpa waktu: digulir sendiri
            Flickable {
                anchors.fill: parent
                anchors.bottomMargin: wave.height + Appearance.spacing.small
                visible: !Lyrics.available && Lyrics.plain.length > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentHeight: words.implicitHeight

                StyledText {
                    id: words

                    width: parent.width
                    text: Lyrics.plain.join("\n")
                    color: Appearance.colors.textDim
                    font.pixelSize: Appearance.font.size.larger
                    lineHeight: 1.35
                    wrapMode: Text.Wrap
                }
            }

            // Menggeser waktu lirik; hanya muncul saat kursor di atas lirik
            StyledRect {
                anchors.right: parent.right
                anchors.top: parent.top
                implicitWidth: shift.implicitWidth + Appearance.padding.small * 2
                implicitHeight: 36
                radius: height / 2
                color: Appearance.colors.surfaceContainerHigh
                opacity: Lyrics.available && hover.hovered ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    Anim {
                        duration: Appearance.anim.durations.small
                    }
                }

                RowLayout {
                    id: shift

                    anchors.centerIn: parent
                    spacing: Appearance.spacing.small

                    IconButton {
                        icon: "remove"
                        size: 18
                        onClicked: Lyrics.nudge(-0.5)
                    }

                    Caption {
                        text: Media.estimated ? "Klik baris yang sedang dinyanyikan" : Lyrics.offset === 0 ? "Waktu lirik" : `${String(Math.abs(Lyrics.offset)).replace(".", ",")} dtk lebih ${Lyrics.offset > 0 ? "lambat" : "cepat"}`
                    }

                    IconButton {
                        icon: "add"
                        size: 18
                        onClicked: Lyrics.nudge(0.5)
                    }
                }
            }
        }

        StyledSlider {
            Layout.fillWidth: true
            visible: Media.length > 0
            thickness: 4
            onRelease: true
            value: Media.progress
            onMoved: v => {
                if (root.player?.canSeek)
                    Media.seek(v * Media.length);
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Appearance.spacing.small

            Caption {
                Layout.preferredWidth: 1
                Layout.fillWidth: true
                text: root.player && Media.length > 0 ? Media.formatTime(Media.position) : ""
            }

            IconButton {
                icon: "skip_previous"
                size: 24
                disabled: !(root.player?.canGoPrevious ?? false)
                onClicked: root.player.previous()
            }

            IconButton {
                icon: Media.playing ? "pause" : "play_arrow"
                type: "filled"
                toggled: true
                size: 28
                padding: Appearance.padding.normal - 2
                disabled: !(root.player?.canTogglePlaying ?? false)
                onClicked: root.player.togglePlaying()
            }

            IconButton {
                icon: "skip_next"
                size: 24
                disabled: !(root.player?.canGoNext ?? false)
                onClicked: root.player.next()
            }

            Caption {
                Layout.preferredWidth: 1
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                text: root.player && Media.length > 0 ? Media.formatTime(Media.length) : ""
            }
        }
    }
}
