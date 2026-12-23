import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.modules.settings
import qs.services
import qs.utils
import "../../utils/LockLayout.js" as LockLayout

// Editor tata letak lockscreen: pratinjau asli di kiri, daftar elemen di kanan. Elemen menempel ke kisi titik.
// Setiap perubahan langsung tersimpan; Ctrl+Z membatalkan.
LazyLoader {
    active: Session.editingLock

    PanelWindow {
        id: win

        property var layout: LockLayout.normalize(Config.lockLayout)
        property var history: []
        property string selected: ""
        property real blur: Config.lockBlur
        property real dim: Config.lockDim
        // Elemen yang baru ditambah; dicarikan tempat setelah ukurannya diketahui
        property string placing: ""
        readonly property string activePreset: LockLayout.presetOf(layout)
        readonly property int pad: Appearance.spacing.huge

        function commit(next: var): void {
            history = history.concat([layout]).slice(-50);
            layout = next;
            Config.set("lockLayout", next);
        }

        function undo(): void {
            shortcuts.forceActiveFocus();
            if (history.length === 0)
                return;
            layout = history[history.length - 1];
            history = history.slice(0, -1);
            Config.set("lockLayout", layout);
            if (!LockLayout.has(layout, selected))
                selected = "";
        }

        // Fokus ditarik dulu: catatan yang sedang diketik tersimpan, dan pintasan tetap hidup saat kolomnya hilang
        function toggle(id: string, on: bool): void {
            shortcuts.forceActiveFocus();
            if (on) {
                placing = id;
                commit(LockLayout.add(layout, id));
                selected = id;
                settle.restart();
            } else {
                commit(LockLayout.remove(layout, id));
                if (!LockLayout.has(layout, id) && selected === id)
                    selected = "";
            }
        }

        function change(changes: var): void {
            commit(LockLayout.update(layout, selected, changes));
        }

        function rects(except: string): var {
            return layout.filter(i => i.id !== except).map(i => scene.slotOf(i.id)).filter(s => s).map(s => ({
                        x: s.pos.x,
                        y: s.pos.y,
                        w: s.width,
                        h: s.height
                    }));
        }

        function nudge(dx: int, dy: int): void {
            const slot = scene.slotOf(selected);
            if (!slot)
                return;
            const c = LockLayout.cell(scene.height);
            change(LockLayout.drop(slot.pos.x + dx * c, slot.pos.y + dy * c, slot.width, slot.height, scene.width, scene.height));
        }

        function cycle(delta: int): void {
            const i = layout.findIndex(o => o.id === selected);
            selected = layout[(i + delta + layout.length) % layout.length].id;
        }

        function close(): void {
            // Kolom teks yang masih aktif menyimpan isinya saat kehilangan fokus
            shortcuts.forceActiveFocus();
            Session.editingLock = false;
        }

        screen: Quickshell.screens.find(s => s.name === Session.editorScreen) ?? Quickshell.screens[0]
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: Appearance.colors.surface
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "me-shell-lock-editor"

        Timer {
            id: settle

            interval: 60
            onTriggered: {
                const slot = scene.slotOf(win.placing);
                if (slot) {
                    const at = LockLayout.free(slot.item, slot.width, slot.height, win.rects(win.placing), scene.width, scene.height);
                    win.layout = LockLayout.update(win.layout, win.placing, at);
                    Config.set("lockLayout", win.layout);
                }
                win.placing = "";
            }
        }

        // Slider latar mengirim nilai terus-menerus; tulis ke file setelah berhenti
        Timer {
            id: saveBackdrop

            interval: 300
            onTriggered: {
                Config.set("lockBlur", win.blur);
                Config.set("lockDim", win.dim);
            }
        }

        // Pengganti Scope Lock: tidak ada password yang diperiksa di sini
        QtObject {
            id: fakeLock

            property string password: ""
            property bool busy: false
            property bool failed: false
            property bool unlocking: false
            property string message: ""
        }

        Item {
            anchors.fill: parent

            // Pintasan editor. Sengaja bukan induk kolom teks, supaya tombol yang diketik di sana tidak ikut sampai ke sini
            Item {
                id: shortcuts

                focus: true
                Component.onCompleted: forceActiveFocus()

                Keys.onPressed: event => {
                    const move = ({
                            [Qt.Key_Left]: [-1, 0],
                            [Qt.Key_Right]: [1, 0],
                            [Qt.Key_Up]: [0, -1],
                            [Qt.Key_Down]: [0, 1]
                        })[event.key];
                    if (event.key === Qt.Key_Escape)
                        win.selected ? win.selected = "" : win.close();
                    else if (event.key === Qt.Key_Z && event.modifiers & Qt.ControlModifier)
                        win.undo();
                    else if (event.key === Qt.Key_Tab)
                        win.cycle(1);
                    else if (event.key === Qt.Key_Backtab)
                        win.cycle(-1);
                    else if (event.key === Qt.Key_Delete && win.selected)
                        win.toggle(win.selected, false);
                    else if (move && win.selected)
                        win.nudge(move[0], move[1]);
                    else
                        return;
                    event.accepted = true;
                }
            }

            // Pratinjau: lockscreen sungguhan seukuran layar, dikecilkan
            Item {
                id: stage

                anchors.left: parent.left
                anchors.right: side.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: win.pad

                readonly property real factor: Math.min(width / win.width, height / win.height)

                StyledClippingRect {
                    anchors.centerIn: parent
                    width: Math.round(win.width * stage.factor)
                    height: Math.round(win.height * stage.factor)
                    radius: Appearance.radius.large

                    LockScene {
                        id: scene

                        width: win.width
                        height: win.height
                        transformOrigin: Item.TopLeft
                        scale: stage.factor
                        lock: fakeLock
                        layout: win.layout
                        editing: true
                        blur: win.blur
                        dim: win.dim
                        handle: handle

                        underlay: Item {
                            width: scene.width
                            height: scene.height

                            MouseArea {
                                anchors.fill: parent
                                onPressed: {
                                    shortcuts.forceActiveFocus();
                                    win.selected = "";
                                }
                            }

                            // Kisi titik; yang ada di bawah elemen terseret menyala
                            Canvas {
                                id: grid

                                // Kotak tujuan setelah menempel, null = tidak ada yang diseret
                                property var target: null
                                property bool centered: false
                                readonly property color dotColor: Appearance.colors.text
                                readonly property color litColor: Appearance.colors.primary

                                anchors.fill: parent
                                opacity: target ? 1 : 0

                                onTargetChanged: {
                                    if (target)
                                        requestPaint();
                                }
                                onPaint: {
                                    const ctx = getContext("2d");
                                    ctx.reset();
                                    const t = target;
                                    const c = LockLayout.cell(height);
                                    const x0 = width / 2 % c;
                                    for (let y = c / 2 % c; y <= height; y += c / 2)
                                        for (let x = x0; x <= width; x += c / 2) {
                                            const lit = t && x >= t.x && x <= t.x + t.w && y >= t.y && y <= t.y + t.h;
                                            const axis = centered && Math.abs(x - width / 2) < 1;
                                            ctx.fillStyle = lit || axis ? litColor : Qt.rgba(dotColor.r, dotColor.g, dotColor.b, 0.22);
                                            const s = lit || axis ? 5 : 3;
                                            ctx.beginPath();
                                            ctx.arc(x, y, s / 2, 0, Math.PI * 2);
                                            ctx.fill();
                                        }
                                }

                                Behavior on opacity {
                                    Anim {
                                        duration: Appearance.anim.durations.small
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Component {
                id: handle

                MouseArea {
                    id: grip

                    property Item slot: null
                    readonly property string itemId: slot?.modelData ?? ""
                    readonly property bool isSelected: win.selected === itemId
                    property bool clash: false
                    property point grab
                    // Tujuan saat ini, hasil LockLayout.drop()
                    property var next: null

                    hoverEnabled: true
                    cursorShape: slot?.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    preventStealing: true

                    onPressed: event => {
                        shortcuts.forceActiveFocus();
                        win.selected = itemId;
                        grab = mapToItem(slot, event.x, event.y);
                    }
                    onPositionChanged: event => {
                        if (!pressed)
                            return;
                        const p = mapToItem(slot.parent, event.x, event.y);
                        const x = p.x - grab.x;
                        const y = p.y - grab.y;
                        // Geseran sekecil ini masih dianggap klik
                        if (!slot.dragging && Math.abs(x - slot.pos.x) + Math.abs(y - slot.pos.y) < 6)
                            return;
                        slot.dragX = Math.max(0, Math.min(scene.width - slot.width, x));
                        slot.dragY = Math.max(0, Math.min(scene.height - slot.height, y));
                        slot.dragging = true;
                        next = LockLayout.drop(slot.dragX, slot.dragY, slot.width, slot.height, scene.width, scene.height);
                        const at = LockLayout.place(next, slot.width, slot.height, scene.width, scene.height);
                        const box = {
                            x: at.x,
                            y: at.y,
                            w: slot.width,
                            h: slot.height
                        };
                        clash = win.rects(itemId).some(o => LockLayout.overlaps(o, box));
                        grid.centered = next.h === "center" && next.x === 0;
                        grid.target = box;
                    }
                    onReleased: {
                        if (!slot.dragging)
                            return;
                        grid.target = null;
                        clash = false;
                        slot.dragging = false;
                        win.change(next);
                    }
                    onCanceled: {
                        grid.target = null;
                        clash = false;
                        slot.dragging = false;
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Appearance.radius.normal
                        color: "transparent"
                        border.width: 2
                        border.color: grip.clash ? Appearance.colors.error : Appearance.colors.primary
                        opacity: grip.isSelected ? 1 : grip.containsMouse ? 0.4 : 0

                        Behavior on opacity {
                            Anim {
                                duration: Appearance.anim.durations.small
                            }
                        }
                    }
                }
            }

            Item {
                id: side

                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.margins: win.pad
                width: 340

                RowLayout {
                    id: header

                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: Appearance.spacing.small

                    StyledText {
                        Layout.fillWidth: true
                        text: "Lockscreen"
                        font.pixelSize: Appearance.font.size.large
                        font.weight: Font.Medium
                    }

                    IconButton {
                        icon: "undo"
                        disabled: win.history.length === 0
                        onClicked: win.undo()
                    }

                    TextButton {
                        type: "filled"
                        text: "Selesai"
                        onClicked: win.close()
                    }
                }

                Flickable {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: header.bottom
                    anchors.bottom: hint.top
                    anchors.topMargin: Appearance.spacing.large
                    anchors.bottomMargin: Appearance.spacing.normal
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentHeight: body.implicitHeight

                    ColumnLayout {
                        id: body

                        width: parent.width
                        spacing: Appearance.spacing.normal

                        Heading {
                            text: "Gaya"
                        }

                        Row {
                            spacing: Appearance.spacing.small

                            Repeater {
                                model: LockLayout.PRESETS

                                TextButton {
                                    required property var modelData

                                    type: win.activePreset === modelData.id ? "tonal" : "quiet"
                                    text: modelData.label
                                    onClicked: {
                                        shortcuts.forceActiveFocus();
                                        win.selected = "";
                                        win.commit(LockLayout.preset(modelData.id));
                                    }
                                }
                            }
                        }

                        Heading {
                            Layout.topMargin: Appearance.spacing.normal
                            text: "Latar"
                        }

                        StyledSlider {
                            Layout.fillWidth: true
                            icon: "blur_on"
                            showValue: true
                            value: win.blur
                            onMoved: v => {
                                win.blur = v;
                                saveBackdrop.restart();
                            }
                        }

                        StyledSlider {
                            Layout.fillWidth: true
                            icon: "contrast"
                            showValue: true
                            value: win.dim
                            onMoved: v => {
                                win.dim = v;
                                saveBackdrop.restart();
                            }
                        }

                        Heading {
                            Layout.topMargin: Appearance.spacing.normal
                            text: "Isi"
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Repeater {
                                model: LockLayout.TYPES

                                StyledRect {
                                    id: row

                                    required property var modelData
                                    readonly property var item: LockLayout.get(win.layout, modelData.id)
                                    readonly property bool on: item !== null
                                    readonly property bool open: on && win.selected === modelData.id

                                    Layout.fillWidth: true
                                    implicitHeight: open ? 40 + options.implicitHeight + Appearance.padding.normal : 40
                                    radius: Appearance.radius.normal
                                    color: open ? Appearance.colors.surfaceContainerLow : "transparent"
                                    clip: true

                                    Item {
                                        width: parent.width
                                        height: 40

                                        MaterialIcon {
                                            id: rowIcon

                                            anchors.left: parent.left
                                            anchors.leftMargin: Appearance.padding.normal
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: row.modelData.icon
                                            color: row.on ? Appearance.colors.text : Appearance.colors.outline
                                        }

                                        StyledText {
                                            anchors.left: rowIcon.right
                                            anchors.leftMargin: Appearance.spacing.normal
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: row.modelData.label
                                            color: row.on ? Appearance.colors.text : Appearance.colors.textDim
                                        }

                                        StateLayer {
                                            radius: row.radius
                                            onClicked: {
                                                shortcuts.forceActiveFocus();
                                                if (!row.on)
                                                    win.toggle(row.modelData.id, true);
                                                else
                                                    win.selected = row.open ? "" : row.modelData.id;
                                            }
                                        }

                                        Caption {
                                            anchors.right: parent.right
                                            anchors.rightMargin: Appearance.padding.normal
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: row.modelData.locked ?? false
                                            text: "Selalu ada"
                                        }

                                        StyledSwitch {
                                            anchors.right: parent.right
                                            anchors.rightMargin: Appearance.padding.normal
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: !(row.modelData.locked ?? false)
                                            checked: row.on
                                            onToggled: v => win.toggle(row.modelData.id, v)
                                        }
                                    }

                                    ColumnLayout {
                                        id: options

                                        x: Appearance.padding.normal
                                        y: 40
                                        width: parent.width - x * 2
                                        visible: row.open
                                        spacing: Appearance.spacing.small

                                        Loader {
                                            Layout.fillWidth: true
                                            active: row.open && row.modelData.id === "note"
                                            visible: active
                                            Keys.onEscapePressed: shortcuts.forceActiveFocus()

                                            sourceComponent: SettingText {
                                                value: row.item?.text ?? ""
                                                placeholder: "Tulis catatan"
                                                onCommitted: v => {
                                                    if (row.item && v !== row.item.text)
                                                        win.commit(LockLayout.update(win.layout, "note", {
                                                            text: v
                                                        }));
                                                }
                                            }
                                        }

                                        SettingCycle {
                                            Layout.fillWidth: true
                                            visible: row.modelData.variants.length > 1
                                            color: Appearance.colors.surfaceContainerHigh
                                            labelWidth: options.width - 76
                                            options: row.modelData.variants.map(o => o[0])
                                            value: row.item?.variant ?? ""
                                            format: v => row.modelData.variants.find(o => o[0] === v)?.[1] ?? ""
                                            onPicked: v => win.change({
                                                variant: v
                                            })
                                        }

                                        SettingCycle {
                                            Layout.fillWidth: true
                                            color: Appearance.colors.surfaceContainerHigh
                                            labelWidth: options.width - 76
                                            wrap: false
                                            options: [0, 1, 2]
                                            value: row.item?.size ?? 1
                                            format: v => LockLayout.SIZE_NAMES[v]
                                            onPicked: v => win.change({
                                                size: v
                                            })
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Caption {
                    id: hint

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    text: "Seret untuk memindahkan, atau pakai tombol panah. Perubahan tersimpan otomatis."
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
