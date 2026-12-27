import QtQuick
import qs.components
import qs.services
import qs.utils

// Lagu yang diputar; kosong kalau tidak ada pemutar. "large" = cover besar dengan progres,
// "ring" = cover bulat yang dikelilingi spektrum dan posisi lagu, "lyrics" = baris lirik yang sedang dinyanyikan, judulnya kecil di bawah.
LockElement {
    id: root

    readonly property var player: Media.active
    readonly property string title: player ? player.trackTitle || I18n.tr("Tanpa judul") : I18n.tr("Judul lagu")
    readonly property string artist: player ? player.trackArtist || player.identity || "" : I18n.tr("Penyanyi")
    readonly property string art: player?.trackArtUrl ?? ""
    readonly property bool shown: player !== null || editing
    readonly property bool wantsLyrics: variant === "lyrics" && shown
    property bool counted: false

    // Lyrics hanya mengambil lirik selama ada yang menampilkannya
    function count(on: bool): void {
        if (on === counted)
            return;
        counted = on;
        Lyrics.users += on ? 1 : -1;
    }

    onWantsLyricsChanged: count(wantsLyrics)
    Component.onCompleted: count(wantsLyrics)
    Component.onDestruction: count(false)

    visible: shown
    implicitWidth: page.item?.implicitWidth ?? 0
    implicitHeight: page.item?.implicitHeight ?? 0

    component Controls: Row {
        property bool previous: false

        IconButton {
            visible: parent.previous
            icon: "skip_previous"
            size: 24
            disabled: !(root.player?.canGoPrevious ?? false)
            onClicked: root.player.previous()
        }

        IconButton {
            icon: Media.playing ? "pause" : "play_arrow"
            size: 24
            disabled: !(root.player?.canTogglePlaying ?? false)
            onClicked: root.player.togglePlaying()
        }

        IconButton {
            icon: "skip_next"
            size: 24
            disabled: !(root.player?.canGoNext ?? false)
            onClicked: root.player.next()
        }
    }

    component Titles: Column {
        id: titles

        property int maxWidth: 280
        property bool centered: false

        spacing: 2

        StyledText {
            x: titles.centered ? (titles.width - width) / 2 : 0
            width: Math.min(implicitWidth, titles.maxWidth)
            text: root.title
            font.weight: Font.Medium
            elide: Text.ElideRight
        }

        StyledText {
            x: titles.centered ? (titles.width - width) / 2 : 0
            width: Math.min(implicitWidth, titles.maxWidth)
            text: root.artist
            color: Appearance.colors.textDim
            elide: Text.ElideRight
        }
    }

    Loader {
        id: page

        sourceComponent: root.variant === "large" ? large : root.variant === "ring" ? ring : root.variant === "lyrics" ? lyrics : compact
    }

    Component {
        id: compact

        Row {
            spacing: Appearance.spacing.normal

            CoverArt {
                width: 56
                height: 56
                source: root.art
            }

            Titles {
                anchors.verticalCenter: parent.verticalCenter
            }

            Controls {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: Appearance.spacing.normal
            }
        }
    }

    Component {
        id: large

        Column {
            spacing: Appearance.spacing.large

            CoverArt {
                width: 260
                height: 260
                radius: Appearance.radius.large
                source: root.art
            }

            Item {
                width: 260
                height: Math.max(names.height, keys.height)

                Titles {
                    id: names

                    anchors.verticalCenter: parent.verticalCenter
                    maxWidth: 260 - keys.width - Appearance.spacing.normal
                }

                Controls {
                    id: keys

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Meter {
                width: 260
                value: Media.progress
                Component.onCompleted: Media.users++
                Component.onDestruction: Media.users--
            }
        }
    }

    Component {
        id: ring

        Column {
            spacing: Appearance.spacing.normal

            DotRing {
                id: spectrum

                values: root.paused ? [] : Media.playing ? Cava.values : root.player === null ? Cava.sample : []
                progress: root.player === null ? 0.4 : Media.length > 0 ? Media.progress : 0
                Component.onCompleted: Media.users++
                Component.onDestruction: Media.users--

                Loader {
                    active: !root.paused
                    sourceComponent: QtObject {
                        Component.onCompleted: Cava.users++
                        Component.onDestruction: Cava.users--
                    }
                }

                CoverArt {
                    anchors.centerIn: parent
                    width: (spectrum.inner - 8) * 2
                    height: width
                    radius: width / 2
                    source: root.art
                }
            }

            Titles {
                anchors.horizontalCenter: parent.horizontalCenter
                centered: true
                maxWidth: 340
            }

            Controls {
                anchors.horizontalCenter: parent.horizontalCenter
                previous: true
            }
        }
    }

    Component {
        id: lyrics

        Column {
            spacing: Appearance.spacing.small

            KaraokeText {
                x: root.alignX(width)
                width: Math.min(implicitWidth, 720)
                text: Lyrics.available ? Lyrics.current || "♪" : root.title
                words: Lyrics.lines[Lyrics.index]?.words ?? null
                active: true
                clock: Lyrics.clock
                running: Media.playing && !root.paused
                align: root.textAlign
                pixelSize: Appearance.font.size.extraLarge
                weight: Font.Medium
                restColor: Appearance.alpha(Appearance.colors.text, 0.45)
            }

            StyledText {
                x: root.alignX(width)
                width: Math.min(implicitWidth, 720)
                text: Lyrics.available ? `${root.title}, ${root.artist}` : root.artist
                color: Appearance.colors.textDim
                elide: Text.ElideRight
            }
        }
    }
}
