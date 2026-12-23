import QtQuick
import QtQuick.Effects
import qs.components
import qs.services
import qs.utils

// Baris lirik yang sedang dinyanyikan di atas wallpaper, dengan baris berikutnya yang redup.
// Kosong kalau lagunya tidak punya lirik tersinkron.
Column {
    id: root

    spacing: Appearance.spacing.small
    opacity: Media.playing && Lyrics.available ? 1 : 0

    Component.onCompleted: Lyrics.users++
    Component.onDestruction: Lyrics.users--

    layer.enabled: true
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowBlur: 0.8
        shadowColor: Appearance.alpha(Appearance.colors.background, 0.8)
        shadowVerticalOffset: 2
    }

    Behavior on opacity {
        Anim {
            duration: Appearance.anim.durations.large
        }
    }

    StyledText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: Lyrics.current || "♪"
        font.pixelSize: Appearance.font.size.extraLarge
        font.weight: Font.Medium
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }

    StyledText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: Lyrics.lines[Lyrics.index + 1]?.text ?? ""
        opacity: 0.7
        font.pixelSize: Appearance.font.size.larger
        elide: Text.ElideRight
    }
}
