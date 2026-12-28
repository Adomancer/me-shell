import Quickshell
import QtQuick
import qs.components
import qs.utils

// Sebaris ikon aplikasi. Yang terpilih berwarna dan lebih besar, sisanya redup; namanya ditulis besar oleh Launcher.
ListView {
    id: root

    readonly property int cell: 76

    signal hovered(item: Item, index: int, x: real, y: real)
    signal activated(index: int)

    // Model diisi langsung (bukan binding) supaya pilihan kembali ke awal setelah isinya berganti, bukan sebelumnya
    function show(items: var): void {
        apps.values = items;
        currentIndex = 0;
        positionViewAtBeginning();
    }

    function move(d: int): void {
        currentIndex = Math.max(0, Math.min(count - 1, currentIndex + d));
    }

    implicitHeight: cell
    orientation: ListView.Horizontal
    interactive: false
    clip: true
    highlightMoveDuration: Appearance.anim.durations.small
    highlightMoveVelocity: -1

    model: ScriptModel {
        id: apps

        objectProp: "key"
    }

    // Ikon yang tetap cocok bergeser ke tempat barunya
    displaced: Transition {
        Anim {
            property: "x"
            easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
        }
    }
    move: Transition {
        Anim {
            property: "x"
            easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
        }
    }

    delegate: Item {
        id: app

        required property var modelData
        required property int index
        readonly property bool current: ListView.isCurrentItem

        width: root.cell
        height: root.cell

        Accessible.role: Accessible.ListItem
        Accessible.name: modelData.title ?? ""

        AppIcon {
            anchors.centerIn: parent
            visible: app.modelData.kind === "app"
            icon: visible ? app.modelData.icon ?? "" : ""
            size: 56
            lit: app.current
            scale: app.current ? 1 : 0.64
            opacity: app.current ? 1 : 0.6

            Behavior on scale {
                Anim {
                    duration: Appearance.anim.durations.small
                }
            }
        }

        MaterialIcon {
            anchors.centerIn: parent
            visible: app.modelData.kind !== "app"
            text: app.modelData.icon ?? ""
            font.pixelSize: 44
            color: app.current ? Appearance.colors.primary : Appearance.colors.textDim
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: mouse => root.hovered(app, app.index, mouse.x, mouse.y)
            onClicked: root.activated(app.index)
        }
    }

    WheelHandler {
        property real turned: 0

        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        orientation: Qt.Vertical
        onWheel: event => {
            turned += event.angleDelta.y;
            const n = Math.trunc(turned / 120);
            if (n !== 0) {
                turned -= n * 120;
                root.move(-n);
            }
        }
    }
}
