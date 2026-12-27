import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.modules.settings
import qs.services
import qs.utils
import "../../utils/DesktopLayout.js" as DesktopLayout
import "../../utils/LockLayout.js" as LockLayout

// Editor widget desktop: pratinjau asli di kiri, daftar widget di kanan. Seret untuk memindahkan, tarik titik di pojok
// untuk mengubah ukuran. Setiap perubahan langsung tersimpan; Ctrl+Z membatalkan.
LazyLoader {
    active: Session.editingDesktop

    PanelWindow {
        id: win

        property var layout: DesktopWidgets.items
        property var past: []
        property var future: []
        // uid widget yang dipilih, 0 = tidak ada
        property int selected: 0
        // Widget yang baru ditambah; dicarikan tempat setelah ukurannya diketahui
        property int placing: 0
        // Perubahan beruntun dari satu slider cukup jadi satu langkah undo
        property string streak: ""
        readonly property string activePreset: DesktopLayout.presetOf(layout)
        readonly property int pad: Appearance.spacing.huge
        // Baris kisi pertama yang tidak tertutup bar
        readonly property real top: Math.ceil((Config.barHeight + 8) / LockLayout.cell(height) * 2) / 2

        function apply(next: var): void {
            layout = next;
            if (selected && !DesktopLayout.get(next, selected))
                selected = 0;
            save.restart();
        }

        function commit(next: var, tag: string): void {
            if (tag === "" || tag !== streak) {
                past = past.concat([layout]).slice(-50);
                future = [];
            }
            streak = tag;
            streakEnd.restart();
            apply(next);
        }

        function undo(): void {
            focusShortcuts();
            if (past.length === 0)
                return;
            streak = "";
            future = future.concat([layout]);
            const back = past[past.length - 1];
            past = past.slice(0, -1);
            apply(back);
        }

        function redo(): void {
            focusShortcuts();
            if (future.length === 0)
                return;
            streak = "";
            past = past.concat([layout]);
            const ahead = future[future.length - 1];
            future = future.slice(0, -1);
            apply(ahead);
        }

        // Fokus ditarik dulu: teks yang sedang diketik tersimpan, dan pintasan tetap hidup saat kolomnya hilang
        function focusShortcuts(): void {
            shortcuts.forceActiveFocus();
        }

        function change(changes: var, tag: string): void {
            commit(DesktopLayout.update(layout, selected, changes), tag);
        }

        function add(next: var): void {
            if (next === layout)
                return;
            commit(next, "");
            placing = next[next.length - 1].uid;
            selected = placing;
            settle.restart();
        }

        function remove(uid: int): void {
            focusShortcuts();
            commit(DesktopLayout.remove(layout, uid), "");
        }

        // Tambatan untuk widget yang dilepas di (x, y): kelipatan setengah sel, tidak di bawah bar
        function snap(x: real, y: real, w: real, h: real): var {
            const at = LockLayout.drop(x, y, w, h, scene.width, scene.height, 0.5, 0);
            if (at.v === "top")
                at.y = Math.max(top, at.y);
            return at;
        }

        function nudge(dx: int, dy: int): void {
            const slot = scene.slotOf(selected);
            if (!slot)
                return;
            const c = LockLayout.cell(scene.height) / 2;
            change(snap(slot.pos.x + dx * c, slot.pos.y + dy * c, slot.width, slot.height), "nudge");
        }

        function cycle(delta: int): void {
            if (layout.length === 0)
                return;
            const i = layout.findIndex(o => o.uid === selected);
            selected = layout[i < 0 ? (delta > 0 ? 0 : layout.length - 1) : (i + delta + layout.length) % layout.length].uid;
        }

        function close(): void {
            // Kolom teks yang masih aktif menyimpan isinya saat kehilangan fokus
            focusShortcuts();
            Session.editingDesktop = false;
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
        WlrLayershell.namespace: "me-shell-desktop-editor"

        Component.onCompleted: {
            // Putuskan dari config: selama editor terbuka, yang berlaku adalah salinan ini
            layout = DesktopWidgets.items;
            selected = DesktopLayout.get(layout, Session.editorWidget) ? Session.editorWidget : 0;
        }
        Component.onDestruction: {
            if (save.running)
                DesktopWidgets.save(layout);
        }

        // Slider dan seretan mengirim nilai terus-menerus; tulis ke file setelah berhenti
        Timer {
            id: save

            interval: 250
            onTriggered: {
                DesktopWidgets.save(win.layout);
                if (!Config.desktopWidgets)
                    Config.set("desktopWidgets", true);
            }
        }

        Timer {
            id: streakEnd

            interval: 800
            onTriggered: win.streak = ""
        }

        Timer {
            id: settle

            interval: 60
            onTriggered: {
                const slot = scene.slotOf(win.placing);
                if (slot && !slot.wide) {
                    const others = win.layout.filter(i => i.uid !== win.placing && i.id !== "visual").map(i => scene.slotOf(i.uid)).filter(s => s).map(s => ({
                                x: s.pos.x,
                                y: s.pos.y,
                                w: s.width,
                                h: s.height
                            }));
                    const at = LockLayout.free(slot.item, slot.width, slot.height, others, scene.width, scene.height);
                    if (at.v === "top")
                        at.y = Math.max(win.top, at.y);
                    win.apply(DesktopLayout.update(win.layout, win.placing, at));
                }
                win.placing = 0;
            }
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
                    const ctrl = event.modifiers & Qt.ControlModifier;
                    const it = DesktopLayout.get(win.layout, win.selected);
                    if (event.key === Qt.Key_Escape)
                        win.selected ? win.selected = 0 : win.close();
                    else if (ctrl && (event.key === Qt.Key_Y || event.key === Qt.Key_Z && event.modifiers & Qt.ShiftModifier))
                        win.redo();
                    else if (ctrl && event.key === Qt.Key_Z)
                        win.undo();
                    else if (ctrl && event.key === Qt.Key_D && it)
                        win.add(DesktopLayout.duplicate(win.layout, win.selected));
                    else if (event.key === Qt.Key_Tab)
                        win.cycle(1);
                    else if (event.key === Qt.Key_Backtab)
                        win.cycle(-1);
                    else if (event.key === Qt.Key_Delete && it)
                        win.remove(win.selected);
                    else if ((event.key === Qt.Key_Plus || event.key === Qt.Key_Equal || event.key === Qt.Key_Minus) && it)
                        win.change({
                            scale: it.scale + (event.key === Qt.Key_Minus ? -0.05 : 0.05)
                        }, "scale");
                    else if (move && it)
                        win.nudge(move[0], move[1]);
                    else
                        return;
                    event.accepted = true;
                }
            }

            // Pratinjau: desktop sungguhan seukuran layar, dikecilkan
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
                    color: Appearance.colors.background

                    Item {
                        width: win.width
                        height: win.height
                        transformOrigin: Item.TopLeft
                        scale: stage.factor

                        Image {
                            anchors.fill: parent
                            source: Wallpaper.current ? `file://${Wallpaper.current}` : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(win.width, win.height)
                            asynchronous: true
                        }

                        MouseArea {
                            anchors.fill: parent
                            onPressed: {
                                win.focusShortcuts();
                                win.selected = 0;
                            }
                        }

                        SnapGrid {
                            id: grid

                            anchors.fill: parent
                        }

                        // Tempat bar, supaya terlihat batas atasnya
                        Rectangle {
                            width: parent.width
                            height: Config.barHeight
                            color: Appearance.colors.surfaceContainerHigh
                        }

                        DesktopScene {
                            id: scene

                            anchors.fill: parent
                            layout: win.layout
                            selected: win.selected
                            editing: true
                            handle: handle
                        }
                    }
                }

                Caption {
                    anchors.centerIn: parent
                    visible: win.layout.length === 0
                    text: I18n.tr("Belum ada widget. Pilih gaya atau tambahkan dari daftar di kanan.")
                    color: Appearance.colors.text
                }
            }

            Component {
                id: handle

                MouseArea {
                    id: grip

                    property Item slot: null
                    readonly property int uid: slot?.modelData ?? 0
                    readonly property bool isSelected: win.selected === uid
                    property point grab
                    // Tujuan saat ini, hasil win.snap()
                    property var next: null

                    function stop(): void {
                        grid.target = null;
                        slot.dragging = false;
                    }

                    hoverEnabled: true
                    cursorShape: slot?.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    preventStealing: true

                    onPressed: event => {
                        win.focusShortcuts();
                        win.selected = uid;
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
                        next = win.snap(slot.dragX, slot.dragY, slot.width, slot.height);
                        const at = LockLayout.place(next, slot.width, slot.height, scene.width, scene.height);
                        grid.centered = next.h === "center" && next.x === 0;
                        grid.target = {
                            x: at.x,
                            y: at.y,
                            w: slot.width,
                            h: slot.height
                        };
                    }
                    onReleased: {
                        if (!slot.dragging)
                            return;
                        stop();
                        win.change(next, "");
                    }
                    onCanceled: stop()

                    Rectangle {
                        anchors.fill: parent
                        radius: Appearance.radius.normal
                        color: "transparent"
                        border.width: 2
                        border.color: Appearance.colors.primary
                        opacity: grip.isSelected ? 1 : grip.containsMouse ? 0.4 : 0

                        Behavior on opacity {
                            Anim {
                                duration: Appearance.anim.durations.small
                            }
                        }
                    }

                    // Penarik ukuran, di pojok yang berlawanan dengan sisi tambatan
                    MouseArea {
                        id: corner

                        readonly property bool atLeft: grip.slot?.item.h === "right"
                        readonly property bool atTop: grip.slot?.item.v === "bottom"
                        property point origin
                        property real startW: 0
                        property real startH: 0

                        x: (atLeft ? 0 : parent.width) - width / 2
                        y: (atTop ? 0 : parent.height) - height / 2
                        width: 36
                        height: 36
                        visible: grip.isSelected && !(grip.slot?.dragging ?? false)
                        hoverEnabled: true
                        preventStealing: true
                        cursorShape: atLeft === atTop ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor

                        onPressed: event => {
                            win.focusShortcuts();
                            origin = mapToItem(grip.slot.parent, event.x, event.y);
                            startW = grip.slot.width;
                            startH = grip.slot.height;
                            grip.slot.liveScale = grip.slot.item.scale;
                            grip.slot.resizing = true;
                        }
                        onPositionChanged: event => {
                            if (!pressed)
                                return;
                            const p = mapToItem(grip.slot.parent, event.x, event.y);
                            // Visualizer selebar layar hanya bisa ditinggikan
                            grip.slot.liveScale = DesktopLayout.resize(grip.slot.item, startW, startH, grip.slot.wide ? 0 : p.x - origin.x, p.y - origin.y);
                        }
                        onReleased: {
                            const scale = grip.slot.liveScale;
                            if (scale !== grip.slot.item.scale)
                                win.change({
                                    scale
                                }, "");
                            grip.slot.resizing = false;
                        }
                        onCanceled: grip.slot.resizing = false

                        Rectangle {
                            anchors.centerIn: parent
                            width: corner.containsMouse || corner.pressed ? 20 : 16
                            height: width
                            radius: width / 2
                            color: Appearance.colors.primary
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
                        text: I18n.tr("Widget desktop")
                        font.pixelSize: Appearance.font.size.large
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    IconButton {
                        icon: "undo"
                        disabled: win.past.length === 0
                        onClicked: win.undo()
                    }

                    IconButton {
                        icon: "redo"
                        disabled: win.future.length === 0
                        onClicked: win.redo()
                    }

                    TextButton {
                        type: "filled"
                        text: I18n.tr("Selesai")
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
                            text: I18n.tr("Gaya")
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: Appearance.spacing.small

                            Repeater {
                                model: DesktopLayout.PRESETS

                                TextButton {
                                    required property var modelData

                                    type: win.activePreset === modelData.id ? "tonal" : "quiet"
                                    text: I18n.tr(modelData.label)
                                    onClicked: {
                                        win.focusShortcuts();
                                        win.selected = 0;
                                        win.commit(DesktopLayout.preset(modelData.id), "");
                                    }
                                }
                            }
                        }

                        Heading {
                            Layout.topMargin: Appearance.spacing.normal
                            visible: win.layout.length > 0
                            text: I18n.tr("Terpasang")
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            visible: win.layout.length > 0
                            spacing: 2

                            Repeater {
                                model: ScriptModel {
                                    values: win.layout.map(i => i.uid)
                                }

                                WidgetRow {
                                    required property int modelData

                                    Layout.fillWidth: true
                                    item: DesktopLayout.get(win.layout, modelData)
                                    open: win.selected === modelData
                                    onToggled: {
                                        win.focusShortcuts();
                                        win.selected = open ? 0 : modelData;
                                    }
                                    onChanged: (changes, tag) => win.commit(DesktopLayout.update(win.layout, modelData, changes), tag)
                                    onDuplicated: win.add(DesktopLayout.duplicate(win.layout, modelData))
                                    onRemoved: win.remove(modelData)
                                    onTyped: win.focusShortcuts()
                                }
                            }
                        }

                        Heading {
                            Layout.topMargin: Appearance.spacing.normal
                            text: I18n.tr("Tambah")
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: Appearance.spacing.small

                            Repeater {
                                model: DesktopLayout.TYPES

                                TextButton {
                                    required property var modelData

                                    icon: modelData.icon
                                    text: I18n.tr(modelData.label)
                                    onClicked: {
                                        win.focusShortcuts();
                                        win.add(DesktopLayout.add(win.layout, modelData.id, modelData.text && I18n.tr(modelData.text)));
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
                    text: I18n.tr("Seret untuk memindahkan, tarik titik di pojok untuk mengubah ukuran. Perubahan tersimpan otomatis.")
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
