import QtQuick
import qs.components
import qs.services
import qs.utils

// Menu power yang menempel di tepi kanan. Aksi berbahaya harus ditahan (mouse atau Enter) sampai
// barisnya terisi penuh; dilepas lebih awal = batal.
Item {
    id: root

    property bool shown: false
    property int current: 0
    // Aksi yang sedang ditahan dan progresnya (0..1)
    property string holding: ""
    property real hold: 0
    readonly property int holdTime: 900

    readonly property var actions: [
        {
            id: "lock",
            label: I18n.tr("Kunci"),
            icon: "lock",
            confirm: false
        },
        {
            id: "logout",
            label: I18n.tr("Keluar"),
            icon: "logout",
            confirm: true
        },
        {
            id: "suspend",
            label: I18n.tr("Tidur"),
            icon: "bedtime",
            confirm: false
        },
        {
            id: "reboot",
            label: "Restart",
            icon: "restart_alt",
            confirm: true
        },
        {
            id: "poweroff",
            label: I18n.tr("Matikan"),
            icon: "power_settings_new",
            confirm: true
        }
    ]

    // Mulai menahan; aksi tanpa konfirmasi langsung jalan
    function press(i: int): void {
        current = i;
        if (!actions[i].confirm) {
            run(i);
            return;
        }
        holding = actions[i].id;
        cancelAnim.stop();
        // Lanjut dari sisa isian kalau baru saja dilepas
        holdAnim.duration = Math.max(1, holdTime * (1 - hold));
        holdAnim.restart();
    }

    function release(): void {
        if (holding === "")
            return;
        holding = "";
        holdAnim.stop();
        cancelAnim.restart();
    }

    function run(i: int): void {
        holding = "";
        hold = 0;
        DrawerState.close();
        switch (actions[i].id) {
        case "lock":
            Session.lock();
            break;
        case "logout":
            Session.logout();
            break;
        case "suspend":
            Session.suspend();
            break;
        case "reboot":
            Session.reboot();
            break;
        case "poweroff":
            Session.poweroff();
            break;
        }
    }

    function move(delta: int): void {
        release();
        current = (current + delta + actions.length) % actions.length;
    }

    implicitWidth: col.implicitWidth + Appearance.padding.large * 2
    implicitHeight: col.implicitHeight + Appearance.padding.large * 2

    onShownChanged: {
        holdAnim.stop();
        holding = "";
        hold = 0;
        current = 0;
        if (shown)
            col.forceActiveFocus();
    }

    Column {
        id: col

        anchors.centerIn: parent
        spacing: 2
        focus: true
        Keys.onEscapePressed: DrawerState.close()
        Keys.onUpPressed: root.move(-1)
        Keys.onDownPressed: root.move(1)
        Keys.onTabPressed: root.move(1)
        Keys.onPressed: event => {
            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !event.isAutoRepeat) {
                root.press(root.current);
                event.accepted = true;
            }
        }
        Keys.onReleased: event => {
            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !event.isAutoRepeat) {
                root.release();
                event.accepted = true;
            }
        }

        Repeater {
            model: root.actions

            StyledClippingRect {
                id: btn

                required property var modelData
                required property int index
                readonly property bool isCurrent: root.current === index
                readonly property bool isHolding: root.holding === modelData.id

                width: 220
                height: 48
                radius: Appearance.radius.normal
                color: isCurrent ? Appearance.colors.surfaceContainerHigh : "transparent"

                // Isian selama ditahan
                Rectangle {
                    width: btn.isCurrent && btn.modelData.confirm ? parent.width * root.hold : 0
                    height: parent.height
                    color: Appearance.colors.errorContainer
                }

                MaterialIcon {
                    id: icon

                    anchors.left: parent.left
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter
                    text: btn.modelData.icon
                    fill: btn.isCurrent ? 1 : 0
                    color: btn.isCurrent ? Appearance.colors.text : Appearance.colors.textDim
                }

                StyledText {
                    anchors.left: icon.right
                    anchors.leftMargin: Appearance.spacing.normal
                    anchors.verticalCenter: parent.verticalCenter
                    text: btn.modelData.label
                }

                Caption {
                    anchors.right: parent.right
                    anchors.rightMargin: Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter
                    visible: btn.isCurrent && btn.modelData.confirm
                    text: I18n.tr("Tahan")
                    color: btn.isHolding ? Appearance.colors.errorContainerText : Appearance.colors.textDim
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: {
                        if (root.current !== btn.index)
                            root.move(btn.index - root.current);
                    }
                    onPressed: root.press(btn.index)
                    onReleased: root.release()
                    onCanceled: root.release()
                }
            }
        }
    }

    // Isi baris selama ditahan; penuh = jalankan
    NumberAnimation {
        id: holdAnim

        target: root
        property: "hold"
        to: 1
        duration: root.holdTime
        onFinished: {
            if (root.holding !== "")
                root.run(root.current);
        }
    }

    // Dilepas lebih awal: baris kosong lagi
    Anim {
        id: cancelAnim

        target: root
        property: "hold"
        to: 0
        duration: Appearance.anim.durations.normal
        easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
    }
}
