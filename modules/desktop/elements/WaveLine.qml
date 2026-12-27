pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Window
import qs.components
import qs.utils

// Lirik satu baris yang mengalir di atas tiga garis bergelombang. Kata yang sedang dinyanyikan selalu di tengah, dan
// bass membuat ombaknya lebih tinggi.
LyricLine {
    id: root

    readonly property int size: 86
    // Letak tiap kata di sepanjang baris: { x, width }
    readonly property var places: {
        let x = 0;
        return words.map(w => {
            const at = x;
            x += measure(w.text) * size;
            return {
                x: at,
                width: measure(w.text.replace(/\s+$/, "")) * size
            };
        });
    }
    readonly property real length: places.length > 0 ? places[places.length - 1].x + places[places.length - 1].width : 0
    readonly property var now: places[Math.max(0, sung - 1)] ?? null
    property real shift: now ? now.x + now.width / 2 - width / 2 : 0
    // Ujung kata terakhir yang sudah dinyanyikan
    property real reach: sung > 0 && now ? now.x + now.width : 0
    property real phase: 0

    spots: []

    Behavior on shift {
        // Baris baru langsung mulai dari kata pertamanya
        enabled: root.rise < 1

        Anim {
            duration: Appearance.anim.durations.extraLarge
            easing.bezierCurve: Appearance.anim.curves.standardDecel
        }
    }

    Behavior on reach {
        Anim {
            duration: Appearance.anim.durations.large
            easing.bezierCurve: Appearance.anim.curves.standardDecel
        }
    }

    FrameAnimation {
        running: root.visible && root.running
        onTriggered: root.phase += Math.min(0.1, frameTime)
    }

    Item {
        id: letters

        width: Math.max(1, root.length)
        height: root.size * 1.4

        Repeater {
            model: root.words

            StyledText {
                id: word

                required property var modelData
                required property int index

                x: root.places[index]?.x ?? 0
                y: (letters.height - height) / 2
                text: modelData.text.replace(/\s+$/, "")
                textFormat: Text.PlainText
                // Merah dibaca wave.frag: sudah dinyanyikan atau belum
                color: Qt.rgba(index < root.sung ? 1 : 0, 0, 0, 1)
                font.family: root.font.family
                font.weight: root.font.weight
                font.pixelSize: root.size
                font.features: ({})
            }
        }
    }

    ShaderEffectSource {
        id: sheetTexture

        // Tekstur terlalu lebar tidak bisa dibuat kartu grafis lama
        readonly property real fit: Math.min(root.density * Screen.devicePixelRatio, 8000 / letters.width)

        sourceItem: letters
        hideSource: true
        visible: false
        textureSize: Qt.size(Math.ceil(letters.width * fit), Math.ceil(letters.height * fit))
    }

    ShaderEffect {
        readonly property ShaderEffectSource letters: sheetTexture
        readonly property real phase: root.phase
        readonly property real swell: root.swell
        readonly property real shift: root.shift - root.rise * 160
        readonly property real gone: root.dry
        readonly property real reach: root.reach - root.shift
        readonly property size size: Qt.size(width, height)
        readonly property size sheet: Qt.size(Math.max(1, root.length), root.size * 1.4)
        readonly property color lineColor: Appearance.colors.primary
        readonly property color restColor: Appearance.alpha(Appearance.colors.text, 0.28)
        readonly property color textColor: Appearance.colors.text

        anchors.fill: parent
        opacity: 1 - root.rise
        fragmentShader: Quickshell.shellPath("assets/shaders/wave.frag.qsb")
    }
}
