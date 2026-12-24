import QtQuick
import qs.utils
import "../utils/Matrix.js" as Matrix

// Layar dot-matrix. Setiap kali `frame` berganti, titik-titiknya berpindah menyusun gambar baru.
// frame dibuat dengan Matrix.text() atau Matrix.level().
Item {
    id: root

    property var frame: ({
            w: 0,
            cells: []
        })
    // Jarak antar titik dan diameter titik
    property real pitch: 3
    property real dot: pitch * 0.8
    property color color: Appearance.colors.text
    property color accent: Appearance.colors.primary
    property color dim: Appearance.colors.track
    // false = langsung ganti, misalnya saat slider diseret
    property bool animated: true
    property int duration: Appearance.anim.durations.large

    property var moves: []
    property real fromW: 0
    property real toW: 0
    // 0..1 waktu linear; pelambatan per titik ada di Matrix.progress
    property real time: 1
    // Titik yang sudah dibuat; hanya bertambah supaya delegate tidak dibongkar tiap ganti gambar
    property int pool: 0
    readonly property real cols: fromW + (toW - fromW) * (1 - Math.pow(1 - time, 3))

    // Posisi titik saat ini, juga di tengah gerakan
    function snapshot(): var {
        const out = [];
        for (const m of moves) {
            const p = Matrix.progress(time, m.x1, toW / 2);
            if (m.s0 + (m.s1 - m.s0) * p < 0.5)
                continue;
            out.push({
                x: m.x0 + (m.x1 - m.x0) * p,
                y: m.y0 + (m.y1 - m.y0) * p,
                t: p < 0.5 ? m.t0 : m.t1
            });
        }
        return out;
    }

    function show(): void {
        const next = frame ?? ({
                w: 0,
                cells: []
            });
        const start = snapshot();
        const width = cols;
        run.stop();
        moves = Matrix.plan(start, next.cells);
        pool = Math.max(pool, Math.ceil(moves.length / 32) * 32);
        toW = next.w;
        if (!animated || start.length === 0) {
            fromW = next.w;
            time = 1;
            return;
        }
        fromW = width;
        time = 0;
        run.start();
    }

    implicitWidth: Math.max(0, cols * pitch - (pitch - dot))
    implicitHeight: 7 * pitch - (pitch - dot)

    onFrameChanged: show()
    Component.onCompleted: show()

    NumberAnimation {
        id: run

        target: root
        property: "time"
        from: 0
        to: 1
        duration: root.duration
    }

    Repeater {
        model: root.pool

        Rectangle {
            required property int index
            readonly property var m: root.moves[index] ?? null
            readonly property real p: m ? Matrix.progress(root.time, m.x1, root.toW / 2) : 0
            readonly property int tone: m ? (p < 0.5 ? m.t0 : m.t1) : 0

            visible: m !== null && scale > 0
            x: m ? root.width / 2 + (m.x0 + (m.x1 - m.x0) * p + (root.toW % 2 === 0 ? 0 : -0.5)) * root.pitch : 0
            y: m ? (m.y0 + (m.y1 - m.y0) * p) * root.pitch : 0
            width: root.dot
            height: root.dot
            radius: root.dot / 2
            scale: m ? m.s0 + (m.s1 - m.s0) * p : 0
            color: tone === 1 ? root.accent : tone === 2 ? root.dim : root.color
        }
    }
}
