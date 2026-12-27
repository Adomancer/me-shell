import QtQuick
import qs.components
import qs.utils
import "../../../utils/LyricsPoster.js" as Poster

// Dasar satu baris lirik yang dianimasikan: menghitung kata yang sudah dinyanyikan (sung), menata katanya sebagai
// poster (spots), dan masuk/keluar. Tampilannya di InkLine, NeonLine, WaveLine, LabelLine, dan FlapLine.
Item {
    id: root

    property var words: []
    // Posisi lagu dalam detik; dibaca saat ada kata yang harus mulai, bukan terus-menerus
    property var clock: () => 0
    property bool running: false
    property string align: "center"
    // Kerasnya bass, 0..1
    property real swell: 0
    // Ukuran tekstur terhadap ukuran elemen, supaya tetap tajam saat widgetnya dibesarkan
    property real density: 1

    // Ruang di sekeliling huruf untuk efeknya
    property int margin: 72
    property int maxSize: 124
    property string family: Appearance.font.family.sans
    property var spots: Poster.layout(words, measure, width - margin * 2, height - margin * 2, maxSize, align)
    // Banyaknya kata yang sudah dinyanyikan
    property int sung: 0
    // 0 = tampil, 1 = sudah pergi
    property real dry: 1
    // 1 = baru datang, 0 = sudah di tempatnya
    property real rise: 0
    readonly property alias font: metrics.font

    visible: dry < 1 && words.length > 0

    function measure(text: string): real {
        return metrics.advanceWidth(text) / metrics.font.pixelSize;
    }

    function show(list: var): void {
        exit.stop();
        // Kosong dulu supaya semua kata dibuat ulang dan animasinya mulai dari awal
        rise = 1;
        words = [];
        sung = 0;
        words = list;
        dry = 0;
        enter.restart();
        sync();
    }

    function leave(): void {
        wake.stop();
        // Bukan visible: itu juga false selama widgetnya sendiri belum tampil, dan baris ini akan tertinggal
        if (dry < 1)
            exit.restart();
    }

    // Hitung kata yang sudah mulai, lalu tidur sampai kata berikutnya
    function sync(): void {
        if (exit.running)
            return;
        const t = clock() + 0.03;
        let n = 0;
        while (n < words.length && words[n].time <= t)
            n++;
        sung = n;
        if (running && n < words.length) {
            wake.interval = Math.max(1, Math.ceil((words[n].time - t) * 1000));
            wake.restart();
        } else {
            wake.stop();
        }
    }

    onRunningChanged: sync()

    Timer {
        id: wake

        onTriggered: root.sync()
    }

    Anim {
        id: enter

        target: root
        property: "rise"
        from: 1
        to: 0
        duration: Appearance.anim.durations.large
        easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
    }

    Anim {
        id: exit

        target: root
        property: "dry"
        to: 1
        duration: Appearance.anim.durations.large
        easing.bezierCurve: Appearance.anim.curves.standard
    }

    FontMetrics {
        id: metrics

        font.family: root.family
        font.weight: Font.Bold
        font.pixelSize: 100
    }
}
