import QtQuick
import qs.components
import qs.modules.lock.elements
import qs.services
import qs.utils

// Lirik lagu yang diputar; kosong kalau tidak ada lagu atau liriknya tidak tersinkron.
// "next" = baris sekarang dan berikutnya, "line" = baris sekarang saja, "list" = lima baris yang bisa diklik.
LockElement {
    id: root

    readonly property bool live: Media.playing && Lyrics.available
    readonly property color restColor: Appearance.alpha(Appearance.colors.text, 0.45)

    // Lebarnya tetap, supaya kotaknya tidak berubah-ubah tiap baris
    implicitWidth: 720
    implicitHeight: page.item?.implicitHeight ?? 0
    visible: opacity > 0
    opacity: live || editing ? 1 : 0

    // Lyrics hanya mengambil lirik selama ada yang menampilkannya
    Component.onCompleted: Lyrics.users++
    Component.onDestruction: Lyrics.users--

    Behavior on opacity {
        Anim {
            duration: Appearance.anim.durations.large
        }
    }

    Loader {
        id: page

        width: root.implicitWidth
        sourceComponent: !root.live && root.editing ? sample : root.variant === "list" ? list : lines
    }

    Component {
        id: lines

        Column {
            spacing: Appearance.spacing.small

            KaraokeText {
                width: parent.width
                text: Lyrics.current || "♪"
                words: Lyrics.lines[Lyrics.index]?.words ?? null
                active: true
                clock: Lyrics.clock
                running: Media.playing
                align: root.textAlign
                pixelSize: Appearance.font.size.extraLarge
                weight: Font.Medium
                restColor: root.restColor
            }

            StyledText {
                width: parent.width
                visible: root.variant === "next"
                horizontalAlignment: root.textAlign
                text: Lyrics.lines[Lyrics.index + 1]?.text ?? ""
                textFormat: Text.PlainText
                opacity: 0.7
                font.pixelSize: Appearance.font.size.larger
                elide: Text.ElideRight
            }
        }
    }

    Component {
        id: list

        LyricsList {
            implicitHeight: 5 * 44
            align: root.textAlign
            pixelSize: Appearance.font.size.large
            restColor: root.restColor
        }
    }

    // Editor tanpa lagu: contoh yang diam, setinggi aslinya
    Component {
        id: sample

        Column {
            readonly property int before: root.variant === "list" ? 2 : 0

            Repeater {
                model: root.variant === "list" ? 5 : root.variant === "next" ? 2 : 1

                StyledText {
                    required property int index
                    readonly property bool now: index === parent.before

                    width: parent.width
                    height: root.variant === "list" ? 44 : implicitHeight + Appearance.spacing.small
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: root.textAlign
                    text: now ? I18n.tr("Baris yang sedang dinyanyikan") : index < parent.before ? I18n.tr("Baris sebelumnya") : I18n.tr("Baris berikutnya")
                    color: now ? Appearance.colors.text : root.restColor
                    font.pixelSize: root.variant === "list" ? Appearance.font.size.large : now ? Appearance.font.size.extraLarge : Appearance.font.size.larger
                    font.weight: now ? Font.Medium : Font.Normal
                }
            }
        }
    }
}
