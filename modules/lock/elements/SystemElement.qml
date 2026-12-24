import QtQuick
import qs.components
import qs.services
import qs.utils

LockElement {
    id: root

    implicitWidth: col.implicitWidth
    implicitHeight: col.implicitHeight

    // SystemStats hanya membaca sensor selama ada yang menampilkannya
    Component.onCompleted: SystemStats.users++
    Component.onDestruction: SystemStats.users--

    component Stat: Row {
        id: stat

        property string label
        property real value
        property string detail

        spacing: Appearance.spacing.large

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            width: 60
            text: stat.label
            color: Appearance.colors.textDim
        }

        Meter {
            anchors.verticalCenter: parent.verticalCenter
            width: 140
            color: Appearance.alpha(Appearance.colors.text, 0.2)
            value: stat.value
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            width: 84
            horizontalAlignment: Text.AlignRight
            text: stat.detail
        }
    }

    Column {
        id: col

        spacing: Appearance.spacing.small

        Stat {
            label: "CPU"
            value: SystemStats.cpu
            detail: `${Math.round(SystemStats.cpu * 100)}%`
        }

        Stat {
            label: I18n.tr("Memori")
            value: SystemStats.memory
            detail: `${SystemStats.memUsedGiB.toFixed(1)} GiB`
        }

        Stat {
            visible: SystemStats.temp > 0
            label: I18n.tr("Suhu")
            value: SystemStats.temp / 100
            detail: `${Math.round(SystemStats.temp)}°`
        }
    }
}
