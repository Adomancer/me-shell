import QtQuick
import qs.components
import qs.services
import qs.utils

// Visualizer titik; hanya ada selama lagu diputar. "wide" = selebar layar (desktop). Di editor tanpa lagu, bentuknya contoh yang diam.
LockElement {
    id: root

    readonly property bool live: !paused && Media.playing && Cava.values.length > 0
    readonly property bool wide: variant === "wide"

    visible: live || editing
    implicitWidth: wide ? stageWidth : 640
    implicitHeight: wide ? 192 : 144

    // Cava hanya jalan selama ada yang menampilkannya
    Loader {
        active: !root.paused
        sourceComponent: QtObject {
            Component.onCompleted: Cava.users++
            Component.onDestruction: Cava.users--
        }
    }

    DotColumns {
        anchors.fill: parent
        cell: root.wide ? 12 : 8
        mirror: root.variant === "mirror"
        peaks: true
        onColor: root.wide ? Appearance.colors.primary : Appearance.colors.text
        peakColor: root.wide ? Appearance.colors.text : Appearance.colors.primary
        values: root.live ? Cava.values : Cava.sample
    }
}
