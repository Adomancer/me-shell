import QtQuick
import qs.utils

// Gambar yang berganti lewat gelombang titik (assets/shaders/halftone.frag). Di luar pergantian hanya satu Image biasa,
// jadi tidak ada beban tambahan. Kalau `source` berganti lagi di tengah jalan, yang terakhir menyusul setelahnya.
Item {
    id: root

    property string source: ""
    // Dari mana gelombangnya mulai, dalam koordinat item ini
    property point origin: Qt.point(width / 2, height / 2)
    property int duration: Appearance.anim.durations.extraLarge
    property bool animated: true
    readonly property bool running: wave.running

    property Layer front: one
    readonly property Layer back: front === one ? two : one

    function load(): void {
        // Tanpa ukuran, gambarnya didekode dalam resolusi asli
        if (running || width <= 0 || height <= 0)
            return;
        if (source === front.wanted) {
            back.wanted = "";
            return;
        }
        back.wanted = source;
        // Gambar yang masih ada di cache langsung siap
        check();
    }

    function check(): void {
        if (running || source === "" || back.wanted !== source)
            return;
        if (back.status === Image.Error) {
            back.wanted = "";
            return;
        }
        if (back.status !== Image.Ready)
            return;
        if (!animated || front.status !== Image.Ready)
            finish();
        else
            wave.restart();
    }

    function finish(): void {
        const old = front;
        front = back;
        old.wanted = "";
    }

    // Bagian gambar yang terlihat dengan PreserveAspectCrop
    function crop(img: Image): point {
        const screen = width / Math.max(1, height);
        const image = img.implicitWidth / Math.max(1, img.implicitHeight);
        return Qt.point(Math.min(1, screen / image), Math.min(1, image / screen));
    }

    onSourceChanged: load()
    onWidthChanged: load()
    onHeightChanged: load()
    Component.onCompleted: load()

    component Layer: Image {
        id: layer

        // Dibandingkan sebagai teks: `source` mengubah tulisan path yang berisi spasi atau tanda baca
        property string wanted: ""

        anchors.fill: parent
        visible: root.front === layer && !root.running
        source: wanted
        fillMode: Image.PreserveAspectCrop
        // Didekode seukuran layar, bukan resolusi asli file
        sourceSize: Qt.size(root.width, root.height)
        asynchronous: true
        onStatusChanged: Qt.callLater(root.check)
    }

    Layer {
        id: one
    }

    Layer {
        id: two
    }

    ShaderEffect {
        id: effect

        property Image from: root.front
        property Image to: root.back
        property real progress: 0
        property real cell: Math.max(12, Math.round(root.height / 45))
        property size size: Qt.size(width, height)
        property point origin: root.origin
        property point cropFrom: root.crop(from)
        property point cropTo: root.crop(to)

        anchors.fill: parent
        visible: root.running
        fragmentShader: Qt.resolvedUrl("../assets/shaders/halftone.frag.qsb")
    }

    NumberAnimation {
        id: wave

        target: effect
        property: "progress"
        from: 0
        to: 1
        duration: root.duration
        easing.type: Easing.OutSine
        onFinished: {
            root.finish();
            Qt.callLater(root.load);
        }
    }
}
