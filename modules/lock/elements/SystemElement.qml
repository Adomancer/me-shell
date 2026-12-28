import QtQuick
import qs.components
import qs.services
import qs.utils

// "dots" = kotak seratus titik per angka, satu titik tiap persen.
LockElement {
    id: root

    readonly property bool dotted: variant === "dots"

    implicitWidth: dotted ? grids.implicitWidth : col.implicitWidth
    implicitHeight: dotted ? grids.implicitHeight : col.implicitHeight

    // SystemStats hanya membaca sensor selama ada yang menampilkannya
    Loader {
        active: !root.paused
        sourceComponent: QtObject {
            Component.onCompleted: SystemStats.users++
            Component.onDestruction: SystemStats.users--
        }
    }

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

    component Hundred: Column {
        id: hundred

        property string label
        property real value
        property string detail
        readonly property int cell: 11
        readonly property int lit: Math.round(Math.max(0, Math.min(1, value)) * 100)
        // Baris penuh, lalu sisanya di baris berikutnya; terisi dari bawah
        readonly property int full: Math.floor(lit / 10)

        spacing: Appearance.spacing.normal

        Item {
            width: hundred.cell * 10
            height: width

            DotTile {
                anchors.fill: parent
                cell: hundred.cell
                color: Appearance.alpha(Appearance.colors.text, 0.2)
            }

            DotTile {
                y: parent.height - height
                width: parent.width
                height: hundred.full * hundred.cell
                visible: height > 0
                cell: hundred.cell
            }

            DotTile {
                y: parent.height - (hundred.full + 1) * hundred.cell
                width: (hundred.lit % 10) * hundred.cell
                height: hundred.cell
                visible: width > 0
                cell: hundred.cell
            }
        }

        Column {
            StyledText {
                text: hundred.detail
                font.pixelSize: Appearance.font.size.larger
                font.weight: Font.Medium
            }

            StyledText {
                text: hundred.label
                color: Appearance.colors.textDim
            }
        }
    }

    Row {
        id: grids

        visible: root.dotted
        spacing: Appearance.spacing.huge

        Hundred {
            label: "CPU"
            value: SystemStats.cpu
            detail: `${Math.round(SystemStats.cpu * 100)}%`
        }

        Hundred {
            label: I18n.tr("Memori")
            value: SystemStats.memory
            detail: `${SystemStats.memUsedGiB.toFixed(1)} GiB`
        }

        Hundred {
            visible: SystemStats.temp > 0
            label: I18n.tr("Suhu")
            value: SystemStats.temp / 100
            detail: `${Math.round(SystemStats.temp)}°`
        }
    }

    Column {
        id: col

        visible: !root.dotted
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
