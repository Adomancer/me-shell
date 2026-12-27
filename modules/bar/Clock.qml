import QtQuick
import qs.components
import qs.services
import qs.utils

// Tanggal dan jam balik di tengah bar. Sebentar berganti menjadi volume, kecerahan, sisa timer, rekaman, atau judul lagu
// baru (Ticker), lalu kembali jadi jam. Klik = panel Hari ini.
StyledRect {
    id: root

    property bool focused: true
    readonly property bool hovered: layer.containsMouse
    readonly property string kind: focused ? Ticker.kind : "clock"
    readonly property bool news: kind !== "clock"
    // Kabar terakhir tetap terbaca selama memudar
    property string lastKind: "volume"
    readonly property string icon: ({
            volume: Audio.muted ? "volume_off" : "volume_up",
            brightness: "light_mode",
            focus: Focus.mode === "break" ? "coffee" : "timer",
            record: "radio_button_checked",
            music: "music_note"
        })[lastKind] ?? ""
    readonly property string message: ({
            volume: Audio.muted ? I18n.tr("Bisu") : `${Math.round(Audio.volume * 100)}%`,
            brightness: `${Math.round(Brightness.value * 100)}%`,
            focus: Focus.text,
            record: Recorder.elapsedText,
            music: Ticker.title
        })[lastKind] ?? ""

    onKindChanged: {
        if (news)
            lastKind = kind;
    }

    implicitWidth: (news ? notice.implicitWidth : face.implicitWidth) + Appearance.padding.normal * 2
    implicitHeight: Config.barHeight - 6
    radius: height / 2
    clip: true

    Behavior on implicitWidth {
        Anim {
            duration: Appearance.anim.durations.normal
            easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
        }
    }

    component Fade: Row {
        property bool on

        anchors.horizontalCenter: parent.horizontalCenter
        y: (parent.height - height) / 2 + (on ? 0 : 8)
        opacity: on ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            Anim {}
        }
        Behavior on y {
            Anim {
                easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
            }
        }
    }

    Fade {
        id: face

        on: !root.news
        spacing: Appearance.spacing.normal

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Time.date.toLocaleString(Time.locale, "ddd d MMM")
            color: Appearance.colors.textDim
        }

        FlipText {
            anchors.verticalCenter: parent.verticalCenter
            text: Time.time
            size: Math.round(Config.barHeight * 0.5)
        }
    }

    Fade {
        id: notice

        on: root.news
        spacing: Appearance.spacing.small

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            fill: 1
            color: root.lastKind === "record" ? Appearance.colors.error : Appearance.colors.primary
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 380)
            text: root.message
            textFormat: Text.PlainText
            font.pixelSize: Appearance.font.size.larger
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
    }

    StateLayer {
        id: layer

        onClicked: DrawerState.toggle("today")
    }
}
