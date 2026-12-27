pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Window
import qs.components
import qs.utils
import "../../../utils/LyricsPoster.js" as Poster

// Lirik sebagai papan neon: tabungnya sudah terpasang, lalu tiap kata berkedip menyala saat dinyanyikan.
LyricLine {
    id: root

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
                readonly property bool on: index < root.sung && root.dry === 0
                property real lit: 0

                x: (spot?.x ?? 0) + root.margin
                y: (spot?.y ?? 0) + root.margin + ((spot?.size ?? 0) * Poster.LEAD - height) / 2
                text: modelData.text.replace(/\s+$/, "")
                textFormat: Text.PlainText
                // Merah dibaca neon.frag sebagai terangnya
                color: Qt.rgba(lit, 0, 0, 1)
                opacity: (1 - root.rise) * (1 - root.dry)
                font.family: root.font.family
                font.weight: root.font.weight
                font.pixelSize: Math.max(1, spot?.size ?? 1)
                font.features: ({})

                Behavior on color {
                    enabled: false
                }

                onOnChanged: {
                    spark.stop();
                    if (on)
                        spark.start();
                    else
                        lit = 0;
                }

                // Gasnya gagal menyala dua kali dulu
                SequentialAnimation {
                    id: spark

                    PropertyAction {
                        target: word
                        property: "lit"
                        value: 0.9
                    }
                    PauseAnimation {
                        duration: 45
                    }
                    PropertyAction {
                        target: word
                        property: "lit"
                        value: 0.15
                    }
                    PauseAnimation {
                        duration: 40 + word.index * 37 % 60
                    }
                    PropertyAction {
                        target: word
                        property: "lit"
                        value: 1
                    }
                    PauseAnimation {
                        duration: 50
                    }
                    PropertyAction {
                        target: word
                        property: "lit"
                        value: 0.45
                    }
                    NumberAnimation {
                        target: word
                        property: "lit"
                        to: 1
                        duration: Appearance.anim.durations.normal
                    }
                }
            }
        }
    }

    ShaderEffectSource {
        id: sharp

        sourceItem: letters
        hideSource: true
        visible: false
        textureSize: Qt.size(Math.ceil(root.width * root.density * Screen.devicePixelRatio), Math.ceil(root.height * root.density * Screen.devicePixelRatio))
    }

    ShaderEffectSource {
        id: small

        sourceItem: letters
        visible: false
        smooth: true
        // Tingkat mipmap kecil dipakai neon.frag sebagai cahaya yang halus
        mipmap: true
        textureSize: Qt.size(Math.ceil(root.width / 2), Math.ceil(root.height / 2))
    }

    ShaderEffect {
        readonly property ShaderEffectSource letters: sharp
        readonly property ShaderEffectSource soft: small
        readonly property real swell: root.swell
        readonly property size size: Qt.size(width, height)
        // Gas neon selalu pekat, walau aksen wallpapernya pucat
        readonly property color tube: Qt.hsva(Math.max(0, Appearance.colors.primary.hsvHue), Appearance.colors.primary.hsvSaturation < 0.05 ? 0 : Math.max(0.72, Appearance.colors.primary.hsvSaturation), 1, 1)
        readonly property color glass: Appearance.alpha(Appearance.colors.text, 0.7)

        anchors.fill: parent
        fragmentShader: Quickshell.shellPath("assets/shaders/neon.frag.qsb")
    }
}
