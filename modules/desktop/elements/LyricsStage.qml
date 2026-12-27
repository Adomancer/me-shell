pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import qs.services
import qs.utils
import "../../../utils/LyricsPoster.js" as Poster

// Panggung lirik yang dianimasikan: dua halaman bergantian, jadi baris lama masih pergi saat baris baru sudah masuk.
// look menentukan tampilannya: "ink", "neon", "wave", "label", atau "flap".
Item {
    id: root

    property string look: "ink"
    property string align: "center"
    // Tidak ada lagu: contoh yang berulang, untuk editor
    property bool demo: false
    // Tidak terlihat: baris baru menunggu sampai terlihat lagi
    property bool paused: false
    property string demoText: ""
    // Lebar layar dalam satuan elemen ini
    property real stageWidth: 1920

    readonly property var line: demo ? null : Lyrics.lines[Lyrics.index] ?? null
    // Papan flap satu untuk semua baris: hurufnya yang berputar, bukan papannya yang ganti
    readonly property bool single: look === "flap"
    property bool second: false
    readonly property LyricLine page: (second && !single ? b : a).item as LyricLine
    property int shownIndex: -2
    property real demoStart: 0

    readonly property real bass: {
        const v = Cava.values;
        const n = Math.min(14, v.length);
        let sum = 0;
        for (let i = 0; i < n; i++)
            sum += v[i];
        // Dibulatkan: perubahan yang tidak terlihat tidak perlu menggambar ulang
        return n > 0 ? Math.round(Math.min(1, sum / n) * 24) / 24 : 0;
    }

    implicitHeight: 400

    function refresh(): void {
        if (!page || paused)
            return;
        const list = demo ? Poster.pieces({
            time: 0.5,
            text: demoText
        }).map((w, i) => ({
                    time: 0.5 + i * 0.4,
                    end: 0.9 + i * 0.4,
                    text: w.text
                })) : Poster.pieces(line);
        // Baris yang sama, tapi waktu per katanya baru datang: tidak perlu ganti halaman
        if (!single && (demo || Lyrics.index !== shownIndex)) {
            page.leave();
            second = !second;
        }
        shownIndex = demo ? -2 : Lyrics.index;
        page.show(list);
    }

    onLookChanged: Qt.callLater(refresh)
    onLineChanged: refresh()
    onPausedChanged: {
        if (!paused && !demo && Lyrics.index !== shownIndex)
            refresh();
    }
    onDemoChanged: {
        if (!demo)
            refresh();
    }
    Component.onCompleted: {
        if (!demo)
            refresh();
    }

    // Cava hanya jalan untuk gaya yang bergerak mengikuti bass
    Loader {
        active: !root.paused && root.look !== "flap" && root.look !== "label"
        sourceComponent: QtObject {
            Component.onCompleted: Cava.users++
            Component.onDestruction: Cava.users--
        }
    }

    Connections {
        target: Media

        // Lagu digeser atau jamnya diukur ulang
        function onAnchored(): void {
            root.page?.sync();
        }
    }

    Timer {
        interval: 5000
        repeat: true
        triggeredOnStart: true
        running: root.demo
        onTriggered: {
            root.demoStart = Date.now();
            root.refresh();
        }
    }

    Component {
        id: ink

        InkLine {}
    }

    Component {
        id: neon

        NeonLine {}
    }

    Component {
        id: wave

        WaveLine {}
    }

    Component {
        id: label

        LabelLine {}
    }

    Component {
        id: flap

        FlapLine {}
    }

    component Page: Loader {
        anchors.fill: parent
        sourceComponent: ({
                neon,
                wave,
                label,
                flap
            })[root.look] ?? ink
        onLoaded: {
            const l = item as LyricLine;
            l.align = Qt.binding(() => root.align);
            l.swell = Qt.binding(() => root.bass);
            l.density = Qt.binding(() => Math.max(1, Math.min(3, root.Window.width / root.stageWidth || 1)));
            l.running = Qt.binding(() => !root.paused && (root.demo || Media.playing));
            l.clock = () => root.demo ? (Date.now() - root.demoStart) / 1000 : Lyrics.clock();
        }
    }

    Page {
        id: a
    }

    Page {
        id: b

        active: !root.single
    }
}
