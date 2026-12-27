import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

// Musik: kaset berlabel cover, judul, lirik, visualizer yang ikut menunjukkan posisi lagu, dan kontrol.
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
            text: I18n.tr("Tidak ada yang diputar")
        }

        Caption {
            Layout.alignment: Qt.AlignHCenter
            text: I18n.tr("Putar lagu di aplikasi mana saja")
        }
    }

    // Cover yang sama, buram, memenuhi panel
    Backdrop {
        anchors.fill: parent
        anchors.margins: -Appearance.padding.large + 8
        visible: root.player !== null && ready
        source: root.player?.trackArtUrl ?? ""
        blur: 1
    }

    Cassette {
        id: cover

        visible: root.player !== null
        anchors.verticalCenter: parent.verticalCenter
        source: root.player?.trackArtUrl ?? ""
        progress: Media.length > 0 ? Media.progress : 0
        playing: Media.playing && root.shown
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
            text: root.player?.trackTitle || I18n.tr("Tanpa judul")
            font.pixelSize: Appearance.font.size.extraLarge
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
                cell: root.hasLyrics ? 6 : 8
                progress: Media.length > 0 ? Media.progress : 1
                values: root.usingCava && Media.playing ? Cava.values : []
            }

            HoverHandler {
                id: hover
            }

            LyricsList {
                anchors.fill: parent
                anchors.bottomMargin: wave.height + Appearance.spacing.small
                visible: Lyrics.available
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
                        text: Media.estimated ? I18n.tr("Klik baris yang sedang dinyanyikan") : Lyrics.offset === 0 ? I18n.tr("Waktu lirik") : I18n.tr(Lyrics.offset > 0 ? "%1 dtk lebih lambat" : "%1 dtk lebih cepat", I18n.decimal(Math.abs(Lyrics.offset)))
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
