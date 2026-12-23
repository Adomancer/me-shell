pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.services
import qs.utils

// Isi satu drawer yang bisa menampilkan beberapa panel bergantian. Panel dibuat saat pertama dibuka lalu
// dipertahankan; ukuran drawer mengikuti panel yang tampil.
FocusScope {
    id: root

    // Nama panel -> Component. Isi panel punya property bool shown.
    required property var pages
    property bool shown: false
    property int maxHeight: 800
    // Panel terakhir tetap tampil selama drawer menutup
    property string current: ""
    readonly property int pad: Appearance.padding.large
    readonly property Item page: {
        for (let i = 0; i < loaders.count; i++) {
            const l = loaders.itemAt(i) as Loader;
            if (l?.item && l.modelData === current)
                return l.item as Item;
        }
        return null;
    }
    property string wanted: DrawerState.active

    function sync(): void {
        if (!(wanted in pages))
            return;
        current = wanted;
        forceActiveFocus();
    }

    implicitWidth: (page?.implicitWidth ?? 0) + pad * 2
    implicitHeight: Math.min(maxHeight, (page?.implicitHeight ?? 0) + pad * 2)

    onWantedChanged: sync()
    Component.onCompleted: sync()
    onShownChanged: {
        if (shown)
            forceActiveFocus();
    }

    Keys.onEscapePressed: DrawerState.close()

    Repeater {
        id: loaders

        model: Object.keys(root.pages)

        Loader {
            id: loader

            required property string modelData
            readonly property bool isCurrent: root.current === modelData
            property bool visited: false

            onIsCurrentChanged: visited = visited || isCurrent
            Component.onCompleted: visited = isCurrent

            x: root.pad
            y: root.pad
            width: item?.implicitWidth ?? 0
            height: root.implicitHeight - root.pad * 2
            active: visited
            focus: isCurrent
            sourceComponent: root.pages[modelData]
            opacity: isCurrent ? 1 : 0
            visible: opacity > 0

            onLoaded: item.shown = Qt.binding(() => root.shown && loader.isCurrent)

            Behavior on opacity {
                Anim {
                    duration: Appearance.anim.durations.small
                }
            }
        }
    }
}
