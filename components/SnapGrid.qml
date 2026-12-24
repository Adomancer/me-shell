import QtQuick
import qs.utils
import "../utils/LockLayout.js" as LockLayout

// Kisi titik editor lockscreen dan widget; hanya terlihat saat menyeret, dan yang di bawah elemen terseret menyala.
Canvas {
    id: root

    // Kotak tujuan setelah menempel, null = tidak ada yang diseret
    property var target: null
    property bool centered: false
    readonly property color dotColor: Appearance.colors.text
    readonly property color litColor: Appearance.colors.primary

    opacity: target ? 1 : 0

    onTargetChanged: {
        if (target)
            requestPaint();
    }
    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const t = target;
        const c = LockLayout.cell(height);
        const x0 = width / 2 % c;
        for (let y = c / 2 % c; y <= height; y += c / 2)
            for (let x = x0; x <= width; x += c / 2) {
                const lit = t && x >= t.x && x <= t.x + t.w && y >= t.y && y <= t.y + t.h;
                const axis = centered && Math.abs(x - width / 2) < 1;
                ctx.fillStyle = lit || axis ? litColor : Qt.rgba(dotColor.r, dotColor.g, dotColor.b, 0.22);
                const s = lit || axis ? 5 : 3;
                ctx.beginPath();
                ctx.arc(x, y, s / 2, 0, Math.PI * 2);
                ctx.fill();
            }
    }

    Behavior on opacity {
        Anim {
            duration: Appearance.anim.durations.small
        }
    }
}
