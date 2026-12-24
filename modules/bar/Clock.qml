import QtQuick
import qs.components
import qs.services
import qs.utils
import "../../utils/Matrix.js" as Matrix

// Jam dot-matrix di tengah bar. Titik-titiknya menyusun ulang jadi volume, kecerahan, sisa timer, rekaman, atau
// judul lagu baru (Ticker), lalu kembali jadi jam. Klik = panel Hari ini.
StyledRect {
    id: root

    property bool focused: true
    readonly property bool hovered: layer.containsMouse
    readonly property string kind: focused ? Ticker.kind : "clock"
    // Judul dengan huruf di luar ASCII (Jepang, Arab, ...) tidak punya titik, jadi tampil sebagai teks biasa
    readonly property bool plain: kind === "music" && !Matrix.supported(Ticker.title)
    readonly property var frame: {
        switch (kind) {
        case "volume":
            return Matrix.level(Audio.muted ? "muted" : "volume", Audio.volume, Audio.muted);
        case "brightness":
            return Matrix.level("brightness", Brightness.value, false);
        case "focus":
            return Matrix.text(Focus.text, {
                icon: Focus.mode === "break" ? "rest" : "focus"
            });
        case "record":
            return Matrix.text(Recorder.elapsedText, {
                icon: "record"
            });
        case "music":
            return plain ? Matrix.text("", {
                icon: "music"
            }) : Matrix.text(Ticker.title, {
                icon: "music",
                maxCols: 120
            });
        default:
            return Matrix.text(Time.time);
        }
    }

    implicitWidth: display.implicitWidth + (plain ? name.width + Appearance.spacing.normal : 0) + Appearance.padding.normal * 2
    implicitHeight: Config.barHeight - 6
    radius: height / 2

    MatrixDisplay {
        id: display

        anchors.left: parent.left
        anchors.leftMargin: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter
        accent: root.kind === "record" ? Appearance.colors.error : Appearance.colors.primary
        frame: root.frame
    }

    StyledText {
        id: name

        anchors.left: display.right
        anchors.leftMargin: Appearance.spacing.normal
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 340)
        text: Ticker.title
        elide: Text.ElideRight
        opacity: root.plain ? 1 : 0

        Behavior on opacity {
            Anim {}
        }
    }

    StateLayer {
        id: layer

        onClicked: DrawerState.toggle("today")
    }
}
