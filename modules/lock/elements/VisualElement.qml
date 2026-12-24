import QtQuick
import qs.components
import qs.services
import qs.utils

// Visualizer titik; hanya ada selama lagu diputar. "wide" = selebar layar (desktop). Di editor tanpa lagu, bentuknya contoh yang diam.
LockElement {
    id: root

    readonly property bool live: Media.playing && Cava.values.length > 0
    readonly property var sample: Array.from({
        length: Cava.bars
    }, (_, i) => 0.25 + 0.6 * Math.abs(Math.sin(i * 0.55) * Math.cos(i * 0.21)))

    visible: live || editing
    readonly property bool wide: variant === "wide"

    implicitWidth: wide ? stageWidth : 640
    implicitHeight: wide ? 194 : 140

    // Cava hanya jalan selama ada yang menampilkannya
    Component.onCompleted: Cava.users++
    Component.onDestruction: Cava.users--

    DotColumns {
        anchors.fill: parent
        columns: Cava.bars
        rows: root.wide ? 14 : 7
        mirror: root.variant === "mirror"
        showOff: false
        onColor: root.wide ? Appearance.colors.primary : Appearance.colors.text
        values: root.live ? Cava.values : root.sample
    }
}
