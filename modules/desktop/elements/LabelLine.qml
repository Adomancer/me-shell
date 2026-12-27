pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.utils
import "../../../utils/LyricsPoster.js" as Poster

// Lirik di pita label timbul: pitanya keluar sepanjang kata yang dinyanyikan, lalu jatuh saat barisnya selesai.
LyricLine {
    id: root

    // Kata tiap baris pita, dan kotaknya: { first, last, x, y, width, size }
    readonly property var strips: {
        const out = [];
        spots.forEach((s, i) => {
            const strip = out[s.row];
            if (!strip)
                out[s.row] = {
                    first: i,
                    last: i,
                    x: s.x,
                    y: s.y,
                    size: s.size
                };
            else
                strip.last = i;
        });
        return out;
    }

    margin: 64
    maxSize: 92

    // Huruf besar, seperti di mesin labelnya
    function measure(text: string): real {
        const t = text.toUpperCase();
        return (metrics.advanceWidth(t) + t.length * 6) / 100 * 0.896;
    }

    FontMetrics {
        id: metrics

        font.family: root.font.family
        font.weight: root.font.weight
        font.pixelSize: 100
    }

    Repeater {
        model: root.strips

        Item {
            id: strip

            required property var modelData
            required property int index
            readonly property int type: Math.max(1, Math.round(modelData.size * 0.896))
            readonly property real pad: modelData.size * 0.22
            readonly property int printed: Math.min(root.sung - 1, modelData.last)
            readonly property var end: printed >= modelData.first ? root.spots[printed] : null
            readonly property real tilt: (index % 2 ? 1 : -1) * (0.7 + index * 0.35)

            x: root.margin + modelData.x - pad
            y: root.margin + modelData.y + root.dry * root.dry * (170 + index * 50)
            width: (root.spots[modelData.last]?.x ?? 0) + (root.spots[modelData.last]?.width ?? 0) - modelData.x + pad * 2
            height: modelData.size * 0.98
            rotation: tilt + root.dry * (index % 2 ? 11 : -9)
            opacity: (1 - root.rise) * (1 - root.dry)

            component Print: Item {
                id: face

                property bool raised: false

                Repeater {
                    model: strip.modelData.last - strip.modelData.first + 1

                    StyledText {
                        id: word

                        required property int index
                        readonly property int at: strip.modelData.first + index
                        readonly property var spot: root.spots[at] ?? null

                        x: strip.pad + (spot?.x ?? 0) - strip.modelData.x
                        y: (strip.height - height) / 2
                        text: (root.words[at]?.text ?? "").trim().toUpperCase()
                        textFormat: Text.PlainText
                        color: face.raised ? Appearance.colors.primaryText : Appearance.alpha(Appearance.colors.text, 0.78)
                        font.family: root.font.family
                        font.weight: root.font.weight
                        font.pixelSize: strip.type
                        font.letterSpacing: strip.type * 0.06
                        font.features: ({})
                        // Tepi terang di bawah huruf: hurufnya ditekan ke pita
                        style: face.raised ? Text.Raised : Text.Normal
                        styleColor: Qt.lighter(Appearance.colors.primary, 1.25)
                    }
                }
            }

            Print {
                anchors.fill: parent
            }

            Item {
                id: tape

                height: parent.height
                width: strip.end ? strip.end.x + strip.end.width - strip.modelData.x + strip.pad * 2 : 0
                visible: width > 1
                clip: true

                Behavior on width {
                    NumberAnimation {
                        duration: Appearance.anim.durations.normal
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.2
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: Qt.lighter(Appearance.colors.primary, 1.12)
                        }
                        GradientStop {
                            position: 0.12
                            color: Appearance.colors.primary
                        }
                        GradientStop {
                            position: 0.88
                            color: Appearance.colors.primary
                        }
                        GradientStop {
                            position: 1
                            color: Qt.darker(Appearance.colors.primary, 1.18)
                        }
                    }
                }

                Print {
                    width: strip.width
                    height: strip.height
                    raised: true
                }
            }
        }
    }
}
