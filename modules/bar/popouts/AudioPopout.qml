import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

// Volume, pilihan perangkat output/input, dan mixer per aplikasi.
ColumnLayout {
    id: root

    component SectionLabel: Caption {
        Layout.fillWidth: true
        Layout.topMargin: Appearance.spacing.normal
        Layout.bottomMargin: 2
    }

    readonly property int pageWidth: 340

    spacing: 2

    RowLayout {
        Layout.fillWidth: true
        spacing: Appearance.spacing.normal

        LevelTile {
            Layout.fillWidth: true
            implicitHeight: 112
            digits: 32
            icon: Audio.muted ? "volume_off" : "volume_up"
            label: Audio.muted ? I18n.tr("Bisu") : "Volume"
            muted: Audio.muted
            value: Audio.volume
            onMoved: v => Audio.setVolume(v)
            onIconClicked: Audio.toggleMute()
        }

        IconButton {
            icon: Audio.micMuted ? "mic_off" : "mic"
            type: "tonal"
            toggled: Audio.micUsers.length > 0
            onClicked: Audio.toggleMic()
        }
    }

    SectionLabel {
        text: "Output"
    }

    Repeater {
        model: Audio.sinks

        ListRow {
            required property PwNode modelData

            icon: modelData === Audio.sink ? "radio_button_checked" : "radio_button_unchecked"
            title: Audio.nameOf(modelData)
            active: modelData === Audio.sink
            onClicked: Audio.setSink(modelData)
        }
    }

    SectionLabel {
        visible: Audio.sources.length > 0
        text: "Input"
    }

    Repeater {
        model: Audio.sources

        ListRow {
            required property PwNode modelData

            icon: modelData === Audio.source ? "radio_button_checked" : "radio_button_unchecked"
            title: Audio.nameOf(modelData)
            active: modelData === Audio.source
            onClicked: Audio.setSource(modelData)
        }
    }

    SectionLabel {
        visible: Audio.streams.length > 0
        text: I18n.tr("Aplikasi")
    }

    Repeater {
        model: Audio.streams

        RowLayout {
            id: stream

            required property PwNode modelData

            Layout.fillWidth: true
            Layout.leftMargin: Appearance.padding.small
            spacing: Appearance.spacing.normal

            AppIcon {
                size: 24
                source: Quickshell.iconPath(stream.modelData.properties["application.icon-name"] || "audio-x-generic", "audio-x-generic")
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                StyledText {
                    Layout.fillWidth: true
                    text: Audio.nameOf(stream.modelData)
                    font.pixelSize: Appearance.font.size.small
                    elide: Text.ElideRight
                }

                StyledSlider {
                    Layout.fillWidth: true
                    implicitHeight: 24
                    value: stream.modelData.audio?.muted ? 0 : (stream.modelData.audio?.volume ?? 0)
                    onMoved: v => Audio.setNodeVolume(stream.modelData, v)
                }
            }
        }
    }
}
