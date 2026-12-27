import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

// Lagu yang diputar: cover, judul, progress yang bisa diklik, dan kontrol. Klik cover = panel Musik.
Item {
    id: root

    readonly property var player: Media.active

    readonly property int pageWidth: 380

    implicitWidth: pageWidth
    implicitHeight: row.implicitHeight

    Backdrop {
        anchors.fill: parent
        anchors.margins: -Appearance.padding.large + 8
        visible: root.player !== null && ready
        source: root.player?.trackArtUrl ?? ""
        blur: 1
    }

    RowLayout {
        id: row

        anchors.fill: parent
        spacing: Appearance.spacing.large

        CoverArt {
            implicitWidth: 112
            implicitHeight: 112
            source: root.player?.trackArtUrl ?? ""

            StateLayer {
                onClicked: DrawerState.open("music")
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: root.player?.trackTitle || I18n.tr("Tidak ada media")
                font.pixelSize: Appearance.font.size.larger
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                text: root.player?.trackArtist || root.player?.identity || ""
                color: Appearance.colors.textDim
                elide: Text.ElideRight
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
                spacing: 0

                StyledText {
                    visible: Media.length > 0
                    text: `${Media.formatTime(Media.position)} / ${Media.formatTime(Media.length)}`
                    color: Appearance.colors.textDim
                    font.pixelSize: Appearance.font.size.small
                }

                Item {
                    Layout.fillWidth: true
                }

                IconButton {
                    icon: "skip_previous"
                    disabled: !(root.player?.canGoPrevious ?? false)
                    onClicked: root.player.previous()
                }

                IconButton {
                    icon: Media.playing ? "pause" : "play_arrow"
                    type: "filled"
                    toggled: true
                    disabled: !(root.player?.canTogglePlaying ?? false)
                    onClicked: root.player.togglePlaying()
                }

                IconButton {
                    icon: "skip_next"
                    disabled: !(root.player?.canGoNext ?? false)
                    onClicked: root.player.next()
                }
            }
        }
    }
}
