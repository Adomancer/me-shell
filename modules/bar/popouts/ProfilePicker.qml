import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

// Pilihan power profile dalam satu baris; yang aktif diberi latar.
StyledRect {
    id: root

    readonly property var profiles: [
        {
            value: PowerProfile.PowerSaver,
            icon: "energy_savings_leaf",
            label: I18n.tr("Hemat")
        },
        {
            value: PowerProfile.Balanced,
            icon: "balance",
            label: I18n.tr("Seimbang")
        },
        {
            value: PowerProfile.Performance,
            icon: "bolt",
            label: I18n.tr("Performa")
        }
    ]

    implicitHeight: 40
    radius: height / 2
    color: Appearance.colors.surfaceContainer

    RowLayout {
        anchors.fill: parent
        anchors.margins: 3
        spacing: 0

        Repeater {
            model: root.profiles

            StyledRect {
                id: btn

                required property var modelData
                readonly property bool isActive: Battery.profile === modelData.value
                readonly property bool usable: modelData.value !== PowerProfile.Performance || Battery.hasPerformance

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                radius: height / 2
                color: isActive ? Appearance.colors.surfaceContainerHighest : "transparent"
                opacity: usable ? 1 : 0.38

                Row {
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: btn.modelData.icon
                        fill: btn.isActive ? 1 : 0
                        font.pixelSize: Appearance.font.size.larger
                        color: btn.isActive ? Appearance.colors.primary : Appearance.colors.textDim
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: btn.modelData.label
                        color: btn.isActive ? Appearance.colors.text : Appearance.colors.textDim
                        font.pixelSize: Appearance.font.size.smaller
                    }
                }

                StateLayer {
                    disabled: !btn.usable
                    onClicked: Battery.setProfile(btn.modelData.value)
                }
            }
        }
    }
}
