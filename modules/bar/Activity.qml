import QtQuick
import qs.components
import qs.services
import qs.utils

// Yang sedang berjalan, di sebelah jam: lagu, timer, rekaman. Kosong kalau tidak ada apa-apa.
Row {
    id: root

    spacing: 2

    component Entry: StyledRect {
        id: entry

        default property alias content: inner.data
        // Popout yang muncul saat kursor di atasnya; kosong = tidak ada
        property string popout: ""
        property color ink: Appearance.colors.text

        signal clicked(var mouse)

        anchors.verticalCenter: parent?.verticalCenter
        implicitWidth: inner.implicitWidth + Appearance.padding.small * 2
        implicitHeight: Config.barHeight - 6
        radius: height / 2

        Row {
            id: inner

            anchors.centerIn: parent
            spacing: Appearance.spacing.small
        }

        StateLayer {
            color: entry.ink
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: mouse => entry.clicked(mouse)
        }

        PopoutTrigger {
            popout: entry.popout
        }
    }

    // Lagu: klik = panel Musik, klik tengah = putar/jeda
    Entry {
        visible: Config.barShowMedia && Media.active !== null
        popout: "media"
        onClicked: mouse => mouse.button === Qt.MiddleButton ? Media.active?.togglePlaying() : DrawerState.toggle("music")

        CoverArt {
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            radius: 5
            source: Media.active?.trackArtUrl ?? ""
            opacity: Media.playing ? 1 : 0.45

            Behavior on opacity {
                Anim {}
            }
        }

    }

    // Timer fokus: klik = panel Fokus
    Entry {
        // Tidak dobel dengan jam yang sedang menampilkannya
        visible: Focus.mode !== "idle" && Ticker.kind !== "focus"
        ink: Appearance.colors.primary
        onClicked: DrawerState.toggle("focus")

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Focus.text
            color: Focus.running ? Appearance.colors.primary : Appearance.colors.textDim
            font.weight: Font.Medium
        }
    }

    // Rekaman: klik = berhenti
    Entry {
        visible: Recorder.recording && Ticker.kind !== "record"
        ink: Appearance.colors.error
        onClicked: Recorder.stop()

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: Appearance.colors.error
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Recorder.elapsedText
            font.weight: Font.Medium
        }
    }
}
