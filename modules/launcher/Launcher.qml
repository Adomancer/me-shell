import Quickshell
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel
import qs.components
import qs.services
import qs.utils
import "../../utils/Calc.js" as Calc
import "../../utils/Fuzzy.js" as Fuzzy
import "../../utils/Matrix.js" as Matrix

// Launcher tanpa panel, ditulis langsung di layar yang meredup. Yang terpilih ditandai warna dan ukuran, bukan
// kotak. Nama aplikasi terpilih melengkapi sendiri apa yang diketik. Ketik awalan untuk mode lain, atau "?" untuk melihat daftarnya:
//   (kosong) aplikasi   / aksi shell   ; clipboard   . emoji   : wallpaper   = kalkulator   > perintah shell
// Tab pindah ke mode berikutnya.
Item {
    id: root

    property bool shown: false

    readonly property var modes: [
        {
            key: "apps",
            prefix: "",
            icon: "search",
            hint: I18n.tr("? untuk mode lain")
        },
        {
            key: "action",
            prefix: "/",
            icon: "bolt",
            hint: I18n.tr("Cari aksi, misalnya kunci atau rekam")
        },
        {
            key: "clip",
            prefix: ";",
            icon: "content_paste",
            hint: I18n.tr("Cari di clipboard")
        },
        {
            key: "emoji",
            prefix: ".",
            icon: "mood",
            hint: I18n.tr("Cari emoji dalam bahasa Inggris")
        },
        {
            key: "wall",
            prefix: ":",
            icon: "wallpaper",
            hint: I18n.tr("Cari wallpaper")
        },
        {
            key: "calc",
            prefix: "=",
            icon: "calculate",
            hint: I18n.tr("Tulis hitungan, misalnya 12*(3+4)")
        },
        {
            key: "run",
            prefix: ">",
            icon: "terminal",
            hint: I18n.tr("Perintah shell")
        },
        {
            key: "help",
            prefix: "?",
            icon: "help",
            hint: I18n.tr("Pilih mode")
        }
    ]

    readonly property string query: input.text
    readonly property var modeInfo: modes.find(m => m.prefix !== "" && query.charAt(0) === m.prefix) ?? modes[0]
    readonly property string mode: modeInfo.key
    readonly property string term: mode === "apps" ? query.trim() : query.slice(1).trim()
    // "strip", "list", "grid", atau "calc"
    readonly property string view: mode === "calc" ? "calc" : mode === "apps" ? "strip" : mode === "wall" || mode === "emoji" ? "grid" : "list"
    readonly property bool showEmpty: results.length === 0 && view !== "calc" && (query !== "" || mode === "clip")

    readonly property int pad: Appearance.padding.large
    readonly property int rowHeight: 48
    readonly property int maxRows: Config.launcherMaxResults
    readonly property int gridCols: mode === "wall" ? 4 : 12
    readonly property int gridRows: mode === "emoji" ? 4 : 2
    readonly property real cellW: Math.floor((width - pad * 2) / gridCols)
    readonly property real cellH: mode === "wall" ? Math.round(cellW * 0.7) : cellW

    // Aksi untuk mode "/". run dipanggil setelah launcher tertutup; keep = launcher tetap terbuka.
    readonly property var actions: [
        {
            icon: "screenshot_region",
            title: I18n.tr("Screenshot area"),
            subtitle: I18n.tr("Klik window atau seret area"),
            run: () => Screenshot.openPicker("screenshot")
        },
        {
            icon: "screenshot_monitor",
            title: I18n.tr("Screenshot layar penuh"),
            run: () => Screenshot.full(false)
        },
        {
            icon: "screen_record",
            title: Recorder.recording ? I18n.tr("Hentikan rekaman") : I18n.tr("Rekam layar"),
            run: () => Recorder.recording ? Recorder.stop() : Screenshot.openPicker("record")
        },
        {
            icon: "colorize",
            title: I18n.tr("Ambil warna dari layar"),
            run: () => Screenshot.pickColor()
        },
        {
            icon: "document_scanner",
            title: I18n.tr("Salin teks dari layar (OCR)"),
            run: () => Screenshot.openPicker("ocr")
        },
        {
            icon: "coffee",
            title: Idle.inhibited ? I18n.tr("Biarkan layar mati lagi") : I18n.tr("Tahan layar tetap menyala"),
            run: () => Idle.toggleInhibit()
        },
        {
            icon: "sports_esports",
            title: GameMode.enabled ? I18n.tr("Matikan mode game") : I18n.tr("Mode game"),
            run: () => GameMode.toggle()
        },
        {
            icon: "nightlight",
            title: NightLight.enabled ? I18n.tr("Matikan lampu malam") : I18n.tr("Lampu malam"),
            run: () => NightLight.toggle()
        },
        {
            icon: "do_not_disturb_on",
            title: Notifs.dnd ? I18n.tr("Matikan jangan ganggu") : I18n.tr("Jangan ganggu"),
            run: () => Notifs.toggleDnd()
        },
        {
            icon: Config.colorMode === "dark" ? "light_mode" : "dark_mode",
            title: Config.colorMode === "dark" ? I18n.tr("Tema terang") : I18n.tr("Tema gelap"),
            run: () => {
                Config.set("colorMode", Config.colorMode === "dark" ? "light" : "dark");
                if (Wallpaper.current)
                    Wallpaper.set(Wallpaper.current);
            }
        },
        {
            icon: "dashboard_customize",
            title: I18n.tr("Atur lockscreen"),
            subtitle: I18n.tr("Pilih isinya dan geser ke mana saja"),
            run: () => Session.editLock()
        },
        {
            icon: "shuffle",
            title: I18n.tr("Wallpaper acak"),
            run: () => {
                if (walls.count > 0)
                    Wallpaper.set(walls.get(Math.floor(Math.random() * walls.count), "filePath"));
            }
        },
        {
            icon: "wallpaper",
            title: I18n.tr("Pilih wallpaper"),
            subtitle: I18n.tr("Semua wallpaper menurut warnanya"),
            run: () => Session.pickWallpaper()
        },
        {
            icon: "content_paste",
            title: I18n.tr("Riwayat clipboard"),
            keep: true,
            run: () => root.setQuery(";")
        },
        {
            icon: "grid_view",
            title: I18n.tr("Overview workspace"),
            run: () => DrawerState.open("overview")
        },
        {
            icon: "today",
            title: I18n.tr("Hari ini"),
            subtitle: I18n.tr("Kalender, cuaca, dan tugas berikutnya"),
            run: () => DrawerState.open("today")
        },
        {
            icon: "music_note",
            title: I18n.tr("Musik"),
            run: () => DrawerState.open("music")
        },
        {
            icon: "tune",
            title: I18n.tr("Sistem"),
            subtitle: I18n.tr("Suara, kecerahan, toggle, dan pemakaian mesin"),
            run: () => DrawerState.open("system")
        },
        {
            icon: "notifications",
            title: I18n.tr("Notifikasi"),
            run: () => DrawerState.open("notifs")
        },
        {
            icon: "monitoring",
            title: I18n.tr("Riwayat pemakaian aplikasi"),
            run: () => DrawerState.open("usage")
        },
        {
            icon: "settings",
            title: I18n.tr("Pengaturan"),
            run: () => DrawerState.open("settings")
        },
        {
            icon: "timer",
            title: Focus.mode === "idle" ? I18n.tr("Mulai fokus %1 menit", Config.focusMinutes) : I18n.tr("%1 %2, jeda/lanjut", Focus.label, Focus.text),
            run: () => Focus.toggle()
        },
        {
            icon: "avg_pace",
            title: "Stopwatch",
            run: () => Focus.startStopwatch()
        },
        {
            icon: "checklist",
            title: I18n.tr("Tugas dan timer"),
            subtitle: I18n.tr("Ketik /todo teks untuk langsung menambah tugas"),
            run: () => DrawerState.open("focus")
        },
        {
            icon: "keyboard",
            title: I18n.tr("Daftar keybind"),
            run: () => DrawerState.open("cheatsheet")
        },
        {
            icon: "system_update_alt",
            title: Updates.count > 0 ? I18n.tr("Perbarui sistem (%1 paket)", Updates.count) : I18n.tr("Perbarui sistem"),
            subtitle: I18n.tr("Buka terminal dan jalankan upgrade"),
            run: () => Updates.upgrade()
        },
        {
            icon: "lock",
            title: I18n.tr("Kunci layar"),
            run: () => Session.lock()
        },
        {
            icon: "bedtime",
            title: I18n.tr("Tidur"),
            run: () => Session.suspend()
        },
        {
            icon: "restart_alt",
            title: "Restart",
            run: () => Session.reboot()
        },
        {
            icon: "power_settings_new",
            title: I18n.tr("Matikan"),
            run: () => Session.poweroff()
        },
        {
            icon: "logout",
            title: I18n.tr("Keluar dari Hyprland"),
            run: () => Session.logout()
        }
    ]

    // Tidak dihitung selama tertutup (aksi dan daftar aplikasi bisa berubah kapan saja)
    readonly property var results: {
        if (!shown && !visible)
            return [];
        switch (mode) {
        case "help":
            return modes.filter(m => m.prefix !== "" && m.key !== "help").map(m => ({
                        kind: "mode",
                        icon: m.icon,
                        title: m.hint,
                        prefix: m.prefix
                    }));
        case "calc":
            {
                const r = Calc.evaluate(term);
                return r === null ? [] : [
                    {
                        kind: "calc",
                        icon: "calculate",
                        title: String(r),
                        subtitle: I18n.tr("Enter untuk menyalin")
                    }
                ];
            }
        case "run":
            return term ? [
                {
                    kind: "run",
                    icon: "terminal",
                    title: term,
                    subtitle: I18n.tr("Jalankan di shell")
                }
            ] : [];
        case "action":
            {
                // "/todo teks" = tambah tugas langsung
                const todo = term.match(/^todo\s+(.+)$/i);
                if (todo)
                    return [
                        {
                            kind: "todo",
                            icon: "add_task",
                            title: todo[1],
                            subtitle: I18n.tr("Enter untuk menambah tugas")
                        }
                    ];
                // sort V4 tidak stabil, jadi tanpa kata kunci urutan asli dipakai apa adanya
                const scored = actions.map(a => ({
                            a,
                            s: Fuzzy.score(term, a.title)
                        })).filter(r => r.s > 0);
                return (term ? scored.sort((x, y) => y.s - x.s) : scored).slice(0, 40).map(r => Object.assign({
                        kind: "action",
                        subtitle: r.a.subtitle ?? ""
                    }, r.a));
            }
        case "clip":
            {
                const t = term.toLowerCase();
                return Clipboard.entries.filter(e => !t || e.text.toLowerCase().includes(t)).slice(0, 50).map(e => {
                    const img = e.text.match(/binary data .*? (\w+) (\d+x\d+)/);
                    return {
                        kind: "clip",
                        icon: e.image ? "image" : "notes",
                        title: img ? I18n.tr("Gambar %1 %2", img[1].toUpperCase(), img[2].replace("x", " × ")) : e.text.replace(/\s+/g, " ").trim(),
                        subtitle: e.image ? I18n.tr("Enter untuk menyalin lagi") : "",
                        line: e.line
                    };
                });
            }
        case "emoji":
            {
                const words = term.toLowerCase().split(/\s+/).filter(w => w);
                return Emojis.list.filter(e => words.every(w => e[1].includes(w))).slice(0, 200).map(e => ({
                            kind: "emoji",
                            glyph: e[0],
                            title: e[1]
                        }));
            }
        case "wall":
            {
                const out = [];
                const t = term.toLowerCase();
                for (let i = 0; i < walls.count; i++) {
                    const name = walls.get(i, "fileName");
                    if (!t || name.toLowerCase().includes(t))
                        out.push({
                            kind: "wall",
                            title: name,
                            path: walls.get(i, "filePath")
                        });
                }
                return out;
            }
        default:
            {
                const apps = Apps.search(term, term ? maxRows : Apps.all.length).map(a => ({
                            kind: "app",
                            key: a.id || a.name,
                            title: a.name,
                            subtitle: a.comment || a.genericName || "",
                            icon: a.icon,
                            entry: a
                        }));
                // Hitungan langsung di mode aplikasi kalau yang diketik jelas rumus ("12*4", bukan "12")
                const r = /[-+*/%^]/.test(term) ? Calc.evaluate(term) : null;
                return r === null ? apps : [
                    {
                        kind: "calc",
                        key: "=",
                        icon: "calculate",
                        title: String(r),
                        subtitle: `${term} =`
                    },
                    ...apps
                ];
            }
        }
    }

    readonly property var current: results[currentIndex()] ?? null
    // Sisa nama aplikasi terpilih di belakang ketikan: "fire" + "fox". Kalau ketikannya bukan awal nama
    // ("vsc"), nama lengkapnya ditulis setelah jarak.
    readonly property bool completes: mode === "apps" && (current?.title ?? "").toLowerCase().startsWith(query.toLowerCase())
    readonly property string ghost: {
        if (mode !== "apps")
            return term === "" && query === modeInfo.prefix ? modeInfo.hint : "";
        if (!current)
            return "";
        return current.kind === "calc" ? `= ${current.title}` : completes ? current.title.slice(query.length) : current.title;
    }
    function currentIndex(): int {
        return view === "strip" ? strip.currentIndex : view === "grid" ? grid.currentIndex : view === "list" ? list.currentIndex : 0;
    }

    function setQuery(q: string): void {
        input.text = q;
        input.cursorPosition = q.length;
    }

    // Pindah mode dengan Tab; kata kunci yang sudah diketik dibawa
    function setMode(i: int): void {
        const m = modes[(i + modes.length) % modes.length];
        setQuery(m.prefix + term);
        input.forceActiveFocus();
    }

    function cycleMode(d: int): void {
        setMode(modes.indexOf(modeInfo) + d);
    }

    function activate(i: int): void {
        const r = results[i];
        if (!r)
            return;
        if (r.kind === "mode") {
            setQuery(r.prefix);
            return;
        }
        if (r.kind === "action") {
            if (r.keep) {
                r.run();
                return;
            }
            DrawerState.close();
            r.run();
            return;
        }
        switch (r.kind) {
        case "app":
            Apps.launch(r.entry);
            break;
        case "calc":
            Quickshell.execDetached(["wl-copy", r.title]);
            Toaster.show("calculate", I18n.tr("Hasil disalin"), r.title, "");
            break;
        case "run":
            Quickshell.execDetached(["sh", "-c", r.title]);
            break;
        case "clip":
            Clipboard.copy(r.line);
            break;
        case "emoji":
            Quickshell.execDetached(["wl-copy", r.glyph]);
            Toaster.show("mood", I18n.tr("Emoji disalin"), `${r.glyph}  ${r.title}`, "");
            break;
        case "wall":
            Wallpaper.set(r.path);
            break;
        case "todo":
            Todo.add(r.title);
            break;
        }
        DrawerState.close();
    }

    implicitWidth: 76 * 12 + pad * 2
    implicitHeight: col.implicitHeight + pad * 2

    onResultsChanged: {
        list.currentIndex = 0;
        grid.currentIndex = 0;
        strip.show(view === "strip" ? results : []);
        // Wallpaper aktif jadi pilihan awal (setelah model grid ikut berganti)
        if (mode === "wall")
            Qt.callLater(() => grid.currentIndex = Math.max(0, results.findIndex(r => r.path === Wallpaper.current)));
    }
    onModeChanged: {
        if (mode === "clip")
            Clipboard.refresh();
    }
    onShownChanged: {
        if (shown) {
            setQuery(DrawerState.launcherQuery);
            hoverGuard.last = Qt.point(-1, -1);
            input.forceActiveFocus();
        }
    }

    // Pindah mode lewat keybind saat launcher sudah terbuka
    Connections {
        target: DrawerState

        function onLauncherQueryChanged(): void {
            if (root.shown && DrawerState.active === "launcher")
                root.setQuery(DrawerState.launcherQuery);
        }
    }

    // Pilih item di bawah kursor hanya kalau mouse benar-benar bergerak, bukan saat isi bergeser
    QtObject {
        id: hoverGuard

        // Koordinat window; x < 0 = belum tercatat sejak dibuka
        property point last: Qt.point(-1, -1)

        function moved(item: Item, x: real, y: real): bool {
            const p = item.mapToItem(null, x, y);
            const m = last.x >= 0 && (p.x !== last.x || p.y !== last.y);
            last = p;
            return m;
        }
    }

    FolderListModel {
        id: walls

        folder: `file://${Config.wallpaperDir}`
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
        showDirs: false
    }

    Column {
        id: col

        x: root.pad
        y: root.pad
        width: root.width - root.pad * 2
        spacing: Appearance.spacing.normal

        // Kolom cari: ikon mode, teks, dan nama item terpilih untuk grid yang tanpa teks
        Item {
            width: parent.width
            height: root.mode === "apps" ? 92 : 56

            MaterialIcon {
                id: modeIcon

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                visible: root.mode !== "apps"
                text: root.modeInfo.icon
                font.pixelSize: 28
                color: Appearance.colors.primary
            }

            Caption {
                id: selected

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? Math.min(implicitWidth, 260) : 0
                visible: root.mode === "emoji" || root.mode === "wall"
                text: root.current?.title ?? ""
                elide: Text.ElideMiddle
            }

            TextInput {
                id: input

                anchors.left: parent.left
                anchors.leftMargin: modeIcon.visible ? modeIcon.width + Appearance.spacing.normal : 0
                anchors.right: selected.left
                anchors.rightMargin: Appearance.spacing.normal
                anchors.verticalCenter: parent.verticalCenter
                color: Appearance.colors.text
                font.family: Appearance.font.family.sans
                font.pixelSize: root.mode === "apps" ? 72 : 36
                font.weight: Font.Medium
                selectByMouse: true
                selectionColor: Appearance.colors.primary
                selectedTextColor: Appearance.colors.primaryText
                clip: true
                cursorDelegate: Rectangle {
                    width: 2
                    color: Appearance.colors.primary

                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: root.visible && input.activeFocus

                        PropertyAction {
                            value: 1
                        }
                        PauseAnimation {
                            duration: 530
                        }
                        PropertyAction {
                            value: 0
                        }
                        PauseAnimation {
                            duration: 530
                        }
                    }
                }

                Keys.onEscapePressed: DrawerState.close()
                Keys.onTabPressed: root.cycleMode(1)
                Keys.onBacktabPressed: root.cycleMode(-1)
                Keys.onReturnPressed: root.activate(root.currentIndex())
                Keys.onEnterPressed: root.activate(root.currentIndex())
                Keys.onUpPressed: root.view === "strip" ? strip.move(-1) : root.view === "grid" ? grid.moveCurrentIndexUp() : list.decrementCurrentIndex()
                Keys.onDownPressed: root.view === "strip" ? strip.move(1) : root.view === "grid" ? grid.moveCurrentIndexDown() : list.incrementCurrentIndex()
                Keys.onPressed: event => {
                    // Di baris aplikasi dan grid, panah kiri/kanan menggeser pilihan, bukan kursor teks
                    if (root.view === "strip" && [Qt.Key_Left, Qt.Key_Right, Qt.Key_PageUp, Qt.Key_PageDown].includes(event.key)) {
                        const page = Math.floor(strip.width / strip.cell);
                        strip.move(event.key === Qt.Key_Left ? -1 : event.key === Qt.Key_Right ? 1 : event.key === Qt.Key_PageUp ? -page : page);
                        event.accepted = true;
                    } else if (root.view === "grid" && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
                        event.key === Qt.Key_Left ? grid.moveCurrentIndexLeft() : grid.moveCurrentIndexRight();
                        event.accepted = true;
                    } else if (root.mode === "clip" && event.key === Qt.Key_Delete) {
                        const r = root.results[list.currentIndex];
                        if (r)
                            Clipboard.remove(r.line);
                        event.accepted = true;
                    }
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    x: input.contentWidth + (root.query === "" || root.completes ? 0 : 12)
                    width: input.width - x
                    visible: text !== "" && width > 0
                    text: root.ghost
                    textFormat: Text.PlainText
                    color: root.current?.kind === "calc" ? Appearance.colors.primary : root.query === "" ? Appearance.colors.textDim : Appearance.colors.outline
                    font: input.font
                    elide: Text.ElideRight
                }
            }
        }

        // Keterangan aplikasi terpilih, dan cara ke mode lain
        Item {
            width: parent.width
            height: about.implicitHeight
            visible: root.view === "strip" && !root.showEmpty

            Caption {
                id: about

                font.pixelSize: Appearance.font.size.larger
                anchors.left: parent.left
                anchors.right: more.left
                anchors.rightMargin: Appearance.spacing.large
                text: root.current?.kind === "app" ? root.current.subtitle || " " : I18n.tr("Enter untuk menyalin")
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            Caption {
                id: more

                font.pixelSize: Appearance.font.size.larger
                anchors.right: parent.right
                visible: root.query === ""
                text: root.modeInfo.hint
                color: Appearance.colors.outline
            }
        }

        AppStrip {
            id: strip

            width: parent.width
            visible: root.view === "strip" && count > 0 && !(count === 1 && root.current?.kind === "calc")
            onHovered: (item, index, x, y) => {
                if (hoverGuard.moved(item, x, y))
                    currentIndex = index;
            }
            onActivated: index => root.activate(index)
        }

        ListView {
            id: list

            width: parent.width
            height: Math.min(count, root.maxRows) * root.rowHeight
            visible: root.view === "list" && count > 0
            clip: true
            model: root.view === "list" ? root.results : []
            highlightFollowsCurrentItem: false
            boundsBehavior: Flickable.StopAtBounds
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

            delegate: Item {
                id: row

                required property var modelData
                required property int index
                readonly property bool current: ListView.isCurrentItem
                readonly property string kind: modelData.kind

                width: ListView.view.width
                height: root.rowHeight

                Item {
                    id: glyph

                    anchors.left: parent.left
                    anchors.leftMargin: Appearance.padding.small
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: row.modelData.icon ?? ""
                        font.pixelSize: 22
                        fill: row.current ? 1 : 0
                        color: row.current ? Appearance.colors.primary : Appearance.colors.textDim
                    }
                }

                Column {
                    anchors.left: glyph.right
                    anchors.leftMargin: Appearance.spacing.large
                    anchors.right: tag.left
                    anchors.rightMargin: Appearance.spacing.normal
                    anchors.verticalCenter: parent.verticalCenter

                    StyledText {
                        width: parent.width
                        text: row.modelData.title
                        color: row.current ? Appearance.colors.primary : Appearance.colors.text
                        font.pixelSize: Appearance.font.size.normal
                        font.family: row.kind === "run" ? Appearance.font.family.mono : Appearance.font.family.sans
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    StyledText {
                        width: parent.width
                        visible: text !== ""
                        text: row.modelData.subtitle ?? ""
                        color: Appearance.colors.textDim
                        font.pixelSize: Appearance.font.size.small
                        elide: Text.ElideRight
                    }
                }

                // Awalan mode, di daftar "?"
                StyledText {
                    id: tag

                    anchors.right: parent.right
                    anchors.rightMargin: Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.prefix ?? ""
                    color: Appearance.colors.textDim
                    font.family: Appearance.font.family.mono
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: mouse => {
                        if (hoverGuard.moved(row, mouse.x, mouse.y))
                            list.currentIndex = row.index;
                    }
                    onClicked: root.activate(row.index)
                }
            }
        }

        // Grid: emoji dan wallpaper
        GridView {
            id: grid

            width: root.cellW * root.gridCols
            height: Math.min(Math.ceil(count / root.gridCols), root.gridRows) * root.cellH
            visible: root.view === "grid" && count > 0
            clip: true
            model: root.view === "grid" ? root.results : []
            cellWidth: root.cellW
            cellHeight: root.cellH
            keyNavigationWraps: false
            highlightFollowsCurrentItem: false
            boundsBehavior: Flickable.StopAtBounds
            // Baris terpilih selalu kelihatan
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)

            delegate: Item {
                id: cell

                required property var modelData
                required property int index
                readonly property bool current: GridView.isCurrentItem
                readonly property string kind: modelData.kind

                width: grid.cellWidth
                height: grid.cellHeight

                StyledText {
                    anchors.centerIn: parent
                    visible: cell.kind === "emoji"
                    text: cell.modelData.glyph ?? ""
                    font.pixelSize: 44
                    scale: cell.current ? 1 : 0.6
                    opacity: cell.current ? 1 : 0.6

                    Behavior on scale {
                        Anim {
                            duration: Appearance.anim.durations.small
                        }
                    }
                }

                // Wallpaper: yang terpilih penuh, sisanya mengecil dan meredup
                StyledClippingRect {
                    anchors.centerIn: parent
                    visible: cell.kind === "wall"
                    width: (parent.width - Appearance.spacing.normal) * (cell.current ? 1 : 0.9)
                    height: (parent.height - Appearance.spacing.normal) * (cell.current ? 1 : 0.9)
                    radius: cell.current ? Appearance.radius.large : Appearance.radius.normal
                    color: Appearance.colors.surfaceContainerHigh
                    opacity: cell.current ? 1 : 0.55

                    Behavior on width {
                        Anim {
                            duration: Appearance.anim.durations.small
                            easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                        }
                    }
                    Behavior on height {
                        Anim {
                            duration: Appearance.anim.durations.small
                            easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                        }
                    }
                    Behavior on radius {
                        Anim {}
                    }
                    Behavior on opacity {
                        Anim {}
                    }

                    Image {
                        anchors.fill: parent
                        source: cell.kind === "wall" && cell.modelData.path ? `file://${cell.modelData.path}` : ""
                        sourceSize: Qt.size(480, 320)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }

                    // Penanda wallpaper yang sedang dipakai
                    StyledRect {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Appearance.padding.small + 2
                        visible: cell.kind === "wall" && cell.modelData.path === Wallpaper.current
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        color: Appearance.colors.primary

                        MaterialIcon {
                            anchors.centerIn: parent
                            text: "check"
                            font.pixelSize: Appearance.font.size.larger
                            color: Appearance.colors.primaryText
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: mouse => {
                        if (hoverGuard.moved(cell, mouse.x, mouse.y))
                            grid.currentIndex = cell.index;
                    }
                    onClicked: root.activate(cell.index)
                }
            }
        }

        // Kalkulator: hasilnya disusun dari titik
        Item {
            width: parent.width
            height: 92
            visible: root.view === "calc"

            MatrixDisplay {
                anchors.left: parent.left
                anchors.leftMargin: Appearance.padding.small
                anchors.verticalCenter: parent.verticalCenter
                pitch: 7
                duration: Appearance.anim.durations.normal
                color: root.results.length > 0 ? Appearance.colors.text : Appearance.colors.outline
                frame: Matrix.text(root.results[0]?.title ?? (root.term === "" ? "0" : "--"), {
                    maxCols: 84
                })
            }
        }

        Caption {
            width: parent.width
            visible: root.showEmpty
            horizontalAlignment: Text.AlignHCenter
            topPadding: Appearance.spacing.large
            bottomPadding: Appearance.spacing.large
            text: root.mode === "clip" && !Clipboard.available ? I18n.tr("Install cliphist untuk riwayat clipboard") : root.mode === "clip" ? I18n.tr("Clipboard masih kosong") : root.mode === "wall" ? I18n.tr("Tidak ada gambar di %1", Config.wallpaperDir) : I18n.tr("Tidak ada hasil")
        }
    }
}
