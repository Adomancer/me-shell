pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Window
import qs.components
import qs.utils
import "../../../utils/LyricsPoster.js" as Poster

// Satu baris lirik sebagai poster. Setiap kata memercikkan tinta tepat saat dinyanyikan, dan hurufnya berbalik warna di
// atas tinta, jadi tintanya sekaligus menunjukkan sudah sampai mana.
LyricLine {
    id: root

    Item {
        id: splats

        anchors.fill: parent

        Repeater {
            model: root.words

            ShaderEffect {
                id: splat

                required property var modelData
                required property int index
                readonly property var spot: root.spots[index] ?? null
                readonly property bool on: index < root.sung

                property real t: 0
                // Nada yang ditahan memercik lebih kuat
                readonly property real power: Math.max(0.75, Math.min(1.5, 0.65 + (modelData.end - modelData.time) * 0.7))
                readonly property real seed: (modelData.time * 7.3 + index * 1.7) % 10
                readonly property size size: Qt.size(width, height)
                readonly property size core: Qt.size((spot?.width ?? 0) / 2 + 9, (spot?.size ?? 0) * 0.46)
                readonly property real drip: spot?.last ? 1 : 0

                visible: t > 0
                x: (spot?.x ?? 0) + root.margin - 90
                // Sedikit turun, supaya ekor huruf seperti g dan y ikut kena tinta
                y: (spot?.y ?? 0) + root.margin - 90 + (spot?.size ?? 0) * 0.06
                width: (spot?.width ?? 0) + 180
                height: (spot?.size ?? 0) * Poster.LEAD + 180
                fragmentShader: Quickshell.shellPath("assets/shaders/splat.frag.qsb")

                onOnChanged: {
                    if (on) {
                        burst.restart();
                    } else {
                        burst.stop();
                        t = 0;
                    }
                }

                // Lajunya diatur di shader: meledak cepat, menetes pelan
                NumberAnimation {
                    id: burst

                    target: splat
                    property: "t"
                    from: 0.01
                    to: 1
                    duration: Appearance.anim.durations.extraLarge * 2.5
                }
            }
        }
    }

    Item {
        id: letters

        anchors.fill: parent

        Repeater {
            model: root.words

            StyledText {
                id: word

                required property var modelData
                required property int index
                readonly property var spot: root.spots[index] ?? null
                readonly property bool on: index < root.sung

                x: (spot?.x ?? 0) + root.margin
                y: (spot?.y ?? 0) + root.margin + ((spot?.size ?? 0) * Poster.LEAD - height) / 2 + root.rise * (16 + index * 5)
                text: modelData.text.replace(/\s+$/, "")
                textFormat: Text.PlainText
                color: "white"
                opacity: (on ? 1 : 0.78) * (1 - root.rise)
                font.family: root.font.family
                font.weight: root.font.weight
                font.pixelSize: Math.max(1, spot?.size ?? 1)
                font.features: ({})

                onOnChanged: {
                    if (on)
                        punch.restart();
                }

                Anim {
                    id: punch

                    target: word
                    property: "scale"
                    from: 1.22
                    to: 1
                    duration: Appearance.anim.durations.large
                    easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                }
            }
        }
    }

    ShaderEffectSource {
        id: splatsTexture

        sourceItem: splats
        hideSource: true
        visible: false
    }

    ShaderEffectSource {
        id: lettersTexture

        sourceItem: letters
        hideSource: true
        visible: false
        textureSize: Qt.size(Math.ceil(root.width * root.density * Screen.devicePixelRatio), Math.ceil(root.height * root.density * Screen.devicePixelRatio))
    }

    ShaderEffect {
        readonly property ShaderEffectSource splats: splatsTexture
        readonly property ShaderEffectSource letters: lettersTexture
        readonly property real swell: root.swell
        readonly property real dry: root.dry
        readonly property size size: Qt.size(width, height)
        readonly property color inkColor: Appearance.colors.primary
        readonly property color inkTextColor: Appearance.colors.primaryText
        readonly property color textColor: Appearance.colors.text

        anchors.fill: parent
        fragmentShader: Quickshell.shellPath("assets/shaders/ink.frag.qsb")
    }
}
