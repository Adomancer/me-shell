import QtQuick
import qs.components
import qs.services
import qs.utils

// Visualizer titik; hanya ada selama lagu diputar. Di editor tanpa lagu, bentuknya contoh yang diam.
LockElement {
    id: root

    readonly property bool live: Media.playing && Cava.values.length > 0
    readonly property var sample: Array.from({
        length: Cava.bars
    }, (_, i) => 0.25 + 0.6 * Math.abs(Math.sin(i * 0.55) * Math.cos(i * 0.21)))

    visible: live || editing
    implicitWidth: 640
    implicitHeight: 140

    // Cava hanya jalan selama ada yang menampilkannya
    Component.onCompleted: Cava.users++
    Component.onDestruction: Cava.users--

    DotColumns {
        anchors.fill: parent
        columns: Cava.bars
        rows: 7
        mirror: root.variant === "mirror"
        showOff: false
        onColor: Appearance.colors.text
        values: root.live ? Cava.values : root.sample
    }
}
