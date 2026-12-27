import QtQuick
import qs.components
import qs.services
import qs.utils
import "../../utils/Tuner.js" as Tuner

// Skala radio di tepi bawah bar, dari ujung ke ujung layar, dengan jarum di "sekarang". Biasanya 24 jam hari ini; selama
// ada yang lain skalanya milik itu: lagu, timer fokus, atau volume dan kecerahan yang baru diubah.
Item {
    id: root

    property bool focused: true
    readonly property string kind: {
        if (focused && (Ticker.kind === "volume" || Ticker.kind === "brightness"))
            return Ticker.kind;
        if (Focus.mode !== "idle" && Focus.countdown)
            return "focus";
        return Media.playing && Media.length > 0 ? "music" : "day";
    }
    readonly property real value: {
        switch (kind) {
        case "volume":
            return Audio.muted ? 0 : Audio.volume;
        case "brightness":
            return Brightness.value;
        case "focus":
            return Focus.progress;
        case "music":
            return Media.progress;
        default:
            return (Time.date.getHours() * 60 + Time.date.getMinutes()) / 1440;
        }
    }
    // Posisi lagu hanya dihitung selama ada yang menampilkannya
    readonly property bool wantsSong: visible && Media.playing
    property bool counted: false

    function count(on: bool): void {
        if (on === counted)
            return;
        counted = on;
        Media.users += on ? 1 : -1;
    }

    onWantsSongChanged: count(wantsSong)
    Component.onCompleted: count(wantsSong)
    Component.onDestruction: count(false)

    readonly property var scale: Tuner.scale(kind, kind === "focus" ? Focus.total : Media.length)
    readonly property real needle: width * Math.max(0, Math.min(1, value))

    implicitHeight: 8

    Repeater {
        model: Math.ceil(root.scale.count)

        StyledRect {
            required property int index
            readonly property real at: index * root.width / root.scale.count

            // Garis pertama tepat di tepi layar, tidak perlu
            visible: index > 0
            x: Math.round(at)
            anchors.bottom: parent?.bottom
            width: 1
            height: index % root.scale.major === 0 ? 7 : index % root.scale.mid === 0 ? 4 : 2
            color: Appearance.alpha(Appearance.colors.text, at <= root.needle ? 0.6 : 0.24)
        }
    }

    Rectangle {
        x: Math.max(0, Math.min(root.width - width, root.needle - width / 2))
        anchors.bottom: parent.bottom
        width: 3
        height: parent.height
        topLeftRadius: 1.5
        topRightRadius: 1.5
        color: Appearance.colors.primary

        Behavior on x {
            Anim {
                duration: Appearance.anim.durations.large
                easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
            }
        }
    }
}
