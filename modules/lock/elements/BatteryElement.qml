import QtQuick
import qs.components
import qs.services
import qs.utils

// "dots" = sepuluh titik, satu titik tiap 10%.
LockElement {
    id: root

    readonly property int percent: Math.round(Battery.percentage * 100)

    visible: Battery.available || editing
    implicitWidth: row.implicitWidth
    implicitHeight: lineHeight

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter

        spacing: Appearance.spacing.normal

        Row {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.variant === "dots"
            spacing: 4

            Repeater {
                model: 10

                StyledRect {
                    required property int index

                    width: 7
                    height: 7
                    radius: 4
                    color: index >= Math.ceil(root.percent / 10) ? Appearance.alpha(Appearance.colors.text, 0.25) : Battery.low ? Appearance.colors.error : Appearance.colors.text
                }
            }
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: Battery.charging ? I18n.tr("Mengisi %1%", root.percent) : Battery.plugged && Battery.available ? I18n.tr("Listrik tersambung") : root.variant === "dots" ? `${root.percent}%` : I18n.tr("Baterai %1%", root.percent)
            color: Battery.low ? Appearance.colors.error : Appearance.colors.text
        }
    }
}
