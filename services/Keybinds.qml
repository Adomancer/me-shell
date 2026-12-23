pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services
import qs.utils

// Keybind shell, dipecah ala JaKooLit di ~/.config/me-shell/hypr/:
//   me-shell.conf  di-source dari hyprland.conf (ditulis ulang setiap start)
//   keybinds.conf  dibuat dari daftar di bawah + perubahan dari menu settings
//   user.conf      milik user, hanya dibuat kalau belum ada
// Kalau Hyprland memakai config Lua (hyprland.lua, Hyprland 0.55+), file-nya me-shell.lua, keybinds.lua, dan
// user.lua, dan hyprland.lua memuat me-shell.lua lewat dofile (dipasang oleh "me-shell hypr").
// Perubahan dari settings disimpan di ~/.config/me-shell/keybinds.json.
Singleton {
    id: root

    readonly property string dir: `${Paths.config}/hypr`
    readonly property string ipc: "qs -c me-shell ipc call"

    // Bisa diubah dari menu settings. Default mengikuti kebiasaan dari serpantinum (SUPER + satu huruf).
    readonly property var defaults: [
        {
            id: "launcher",
            label: "Launcher",
            mods: "SUPER",
            key: "D",
            cmd: "drawers toggle launcher"
        },
        {
            id: "clipboard",
            label: "Riwayat clipboard",
            mods: "SUPER",
            key: "C",
            cmd: "drawers launcher ';'"
        },
        {
            id: "wallpaper",
            label: "Pilih wallpaper",
            mods: "SUPER",
            key: "W",
            cmd: "drawers launcher :"
        },
        {
            id: "emoji",
            label: "Pemilih emoji",
            mods: "SUPER",
            key: "PERIOD",
            cmd: "drawers launcher ."
        },
        {
            id: "today",
            label: "Hari ini: kalender dan cuaca",
            mods: "SUPER",
            key: "S",
            cmd: "drawers toggle today"
        },
        {
            id: "music",
            label: "Musik",
            mods: "SUPER",
            key: "M",
            cmd: "drawers toggle music"
        },
        {
            id: "system",
            label: "Sistem dan toggle cepat",
            mods: "SUPER",
            key: "B",
            cmd: "drawers toggle system"
        },
        {
            id: "notifs",
            label: "Notifikasi",
            mods: "SUPER SHIFT",
            key: "N",
            cmd: "drawers toggle notifs"
        },
        {
            id: "focus",
            label: "Fokus, tugas, dan pemakaian",
            mods: "SUPER",
            key: "T",
            cmd: "drawers toggle focus"
        },
        {
            id: "network",
            label: "Jaringan",
            mods: "SUPER",
            key: "N",
            cmd: "drawers popout network"
        },
        {
            id: "audio",
            label: "Suara",
            mods: "SUPER",
            key: "V",
            cmd: "drawers popout audio"
        },
        {
            id: "settings",
            label: "Pengaturan",
            mods: "SUPER",
            key: "H",
            cmd: "drawers toggle settings"
        },
        {
            id: "overview",
            label: "Overview workspace",
            mods: "SUPER",
            key: "TAB",
            cmd: "drawers toggle overview"
        },
        {
            id: "cheatsheet",
            label: "Daftar keybind",
            mods: "SUPER",
            key: "SLASH",
            cmd: "drawers toggle cheatsheet"
        },
        {
            id: "bar",
            label: "Sembunyikan atau tampilkan bar",
            mods: "SUPER",
            key: "A",
            cmd: "bar toggle"
        },
        {
            id: "screenshot",
            label: "Screenshot area atau window",
            mods: "",
            key: "Print",
            cmd: "picker open"
        },
        {
            id: "screenshotEdit",
            label: "Screenshot area, lalu edit",
            mods: "SHIFT",
            key: "Print",
            cmd: "picker edit"
        },
        {
            id: "screenshotFull",
            label: "Screenshot layar penuh",
            mods: "SUPER",
            key: "Print",
            cmd: "picker screen"
        },
        {
            id: "screenshotFullEdit",
            label: "Screenshot layar penuh, lalu edit",
            mods: "SUPER SHIFT",
            key: "Print",
            cmd: "picker screenEdit"
        },
        {
            id: "record",
            label: "Rekam layar (mulai atau berhenti)",
            mods: "SUPER SHIFT",
            key: "R",
            cmd: "recorder region"
        },
        {
            id: "colorPicker",
            label: "Ambil warna dari layar",
            mods: "SUPER SHIFT",
            key: "C",
            cmd: "picker color"
        },
        {
            id: "ocr",
            label: "Salin teks dari layar",
            mods: "SUPER SHIFT",
            key: "T",
            cmd: "picker ocr"
        },
        {
            id: "session",
            label: "Menu sesi: tidur, restart, matikan",
            mods: "CTRL ALT",
            key: "P",
            cmd: "drawers toggle session"
        },
        {
            id: "lock",
            label: "Kunci layar",
            mods: "SUPER",
            key: "L",
            cmd: "lock lock"
        }
    ]

    // Nama semua aksi milik shell; dipakai daftar keybind untuk memisahkannya dari bind lain
    readonly property var labels: [...binds.map(b => b.label), "Muat ulang shell"]

    // Tombol khusus keyboard, tidak diubah dari settings: [jenis bind, mods, key, perintah, keterangan]
    readonly property var fixed: [
        ["bindel", "", "XF86AudioRaiseVolume", "volume up", "Volume naik"],
        ["bindel", "", "XF86AudioLowerVolume", "volume down", "Volume turun"],
        ["bindel", "ALT", "XF86AudioRaiseVolume", "volume upPrecise", "Volume naik 1%"],
        ["bindel", "ALT", "XF86AudioLowerVolume", "volume downPrecise", "Volume turun 1%"],
        ["bindl", "", "XF86AudioMute", "volume mute", "Bisukan suara"],
        ["bindl", "", "XF86AudioMicMute", "volume mic", "Bisukan mikrofon"],
        ["bindl", "", "XF86AudioPause", "media playPause", "Putar atau jeda"],
        ["bindl", "", "XF86AudioPlay", "media playPause", "Putar atau jeda"],
        ["bindl", "", "XF86AudioNext", "media next", "Lagu berikutnya"],
        ["bindl", "", "XF86AudioPrev", "media previous", "Lagu sebelumnya"],
        ["bindl", "", "XF86AudioStop", "media stop", "Hentikan lagu"],
        ["bindel", "", "XF86MonBrightnessUp", "brightness up", "Layar lebih terang"],
        ["bindel", "", "XF86MonBrightnessDown", "brightness down", "Layar lebih redup"],
        ["bindl", "", "XF86PowerOff", "lock lock", "Kunci layar"],
        // bindn: tombol tetap sampai ke aplikasi, shell hanya ikut membaca status lock untuk toast
        ["bindn", "", "Caps_Lock", "keyboard locks", ""],
        ["bindn", "", "Num_Lock", "keyboard locks", ""]
    ]

    // Muat ulang shell; kalau shell sedang mati (crash), tombol yang sama menyalakannya lagi
    readonly property string restartCmd: `${ipc} shell reload || qs -n -d -c me-shell`

    // Daftar yang sedang dipakai: default + perubahan dari keybinds.json
    readonly property var binds: defaults.map(d => Object.assign({}, d, adapter.overrides[d.id] ?? {}))
    // true = ada perubahan yang belum ditulis ke keybinds.conf
    property bool dirty: false

    function setBind(id: string, mods: string, key: string): void {
        const o = Object.assign({}, adapter.overrides);
        o[id] = {
            mods,
            key
        };
        adapter.overrides = o;
        store.writeAdapter();
        dirty = true;
    }

    function resetAll(): void {
        adapter.overrides = {};
        store.writeAdapter();
        dirty = true;
    }

    function generate(): string {
        const lines = ["# Dibuat otomatis oleh me-shell dari menu settings. Jangan diedit, pakai user.conf.", `$meshell = ${ipc}`, ""];
        const add = (type, mods, key, desc, action) => {
            lines.push(`unbind = ${mods}, ${key}`);
            lines.push(desc ? `${type}d = ${mods}, ${key}, ${desc.replace(/,/g, "")}, ${action}` : `${type} = ${mods}, ${key}, ${action}`);
        };
        for (const b of binds)
            add("bind", b.mods, b.key, b.label, `exec, $meshell ${b.cmd}`);
        add("bind", "SUPER", "R", "Muat ulang shell", `exec, ${restartCmd}`);
        for (const f of fixed)
            add(f[0], f[1], f[2], f[4], `exec, $meshell ${f[3]}`);
        for (let i = 1; i <= 10; i++) {
            add("bind", "SUPER", i % 10, `Ke workspace ${i}`, `workspace, ${i}`);
            add("bind", "SUPER SHIFT", i % 10, `Pindah window ke workspace ${i}`, `movetoworkspace, ${i}`);
        }
        return lines.join("\n") + "\n";
    }

    // Bind tipe hyprlang -> flag hl.bind. bindel = locked + repeating, bindl = locked, bindn = non_consuming
    readonly property var luaFlags: ({
            bind: "",
            bindel: "locked = true, repeating = true",
            bindl: "locked = true",
            bindn: "non_consuming = true"
        })

    function luaStr(s: string): string {
        return '"' + String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"';
    }

    function generateLua(): string {
        const lines = [
            "-- Dibuat otomatis oleh me-shell dari menu settings. Jangan diedit, pakai user.lua.",
            `local meshell = ${luaStr(ipc + " ")}`,
            "",
            "-- Bind lama di kombinasi yang sama dilepas dulu (hyprland.lua bisa sudah memakainya untuk hal lain),",
            "-- supaya satu tombol tidak menjalankan dua hal. Satu bind yang gagal (misalnya nama tombol salah)",
            "-- tidak menghentikan bind lain; errornya dikumpulkan dan ditampilkan Hyprland di akhir file.",
            "local errs = {}",
            "local function bind(mods, key, action, flags)",
            "    local rev = {}",
            "    for i = #mods, 1, -1 do",
            "        rev[#rev + 1] = mods[i]",
            "    end",
            "    mods[#mods + 1] = key",
            "    rev[#rev + 1] = key",
            "    local keys = table.concat(mods, \" + \")",
            "    -- hl.unbind membedakan urutan modifier: lepas juga \"SHIFT + SUPER + X\"",
            "    pcall(hl.unbind, keys)",
            "    pcall(hl.unbind, table.concat(rev, \" + \"))",
            "    local ok, err = pcall(hl.bind, keys, action, flags)",
            "    if not ok then",
            "        errs[#errs + 1] = tostring(err)",
            "    end",
            "end",
            "local exec = hl.dsp.exec_cmd",
            ""
        ];
        const add = (type, mods, key, desc, action) => {
            const m = mods.split(/\s+/).filter(x => x !== "").map(luaStr).join(", ");
            const flags = [desc ? `description = ${luaStr(desc)}` : "", luaFlags[type]].filter(x => x).join(", ");
            lines.push(`bind({ ${m} }, ${luaStr(key)}, ${action}, { ${flags} })`);
        };
        for (const b of binds)
            add("bind", b.mods, b.key, b.label, `exec(meshell .. ${luaStr(b.cmd)})`);
        add("bind", "SUPER", "R", "Muat ulang shell", `exec(${luaStr(restartCmd)})`);
        lines.push("");
        for (const f of fixed)
            add(f[0], f[1], f[2], f[4], `exec(meshell .. ${luaStr(f[3])})`);
        lines.push("", "for i = 1, 10 do", "    local ws, key = tostring(i), tostring(i % 10)", "    bind({ \"SUPER\" }, key, hl.dsp.focus({ workspace = ws }), { description = \"Ke workspace \" .. ws })", "    bind({ \"SUPER\", \"SHIFT\" }, key, hl.dsp.window.move({ workspace = ws }), { description = \"Pindah window ke workspace \" .. ws })", "end");
        lines.push("", "if #errs > 0 then", "    error(table.concat(errs, \"\\n\"), 0)", "end");
        return lines.join("\n") + "\n";
    }

    function mainLua(): string {
        return [
            "-- Dibuat oleh me-shell, ditulis ulang setiap shell start. hyprland.lua memuatnya dengan:",
            `--   dofile(${luaStr(dir + "/me-shell.lua")})`,
            "",
            "hl.on(\"hyprland.start\", function()",
            "    hl.exec_cmd(\"qs -n -c me-shell\")",
            "end)",
            "",
            "-- Aplikasi Electron/Chromium (VS Code, Discord, Brave) jalan native di Wayland, tidak buram lewat XWayland",
            "hl.env(\"ELECTRON_OZONE_PLATFORM_HINT\", \"auto\")",
            "",
            "hl.config({ misc = { allow_session_lock_restore = true } })",
            "",
            "-- Muat file kalau ada. Error satu file tidak menghentikan yang lain; semuanya ditampilkan di akhir",
            "local errs = {}",
            "local function load(file)",
            "    local f = io.open(file, \"r\")",
            "    if f then",
            "        f:close()",
            "        local ok, err = pcall(dofile, file)",
            "        if not ok then",
            "            errs[#errs + 1] = tostring(err)",
            "        end",
            "    end",
            "end",
            `load(${luaStr(dir + "/keybinds.lua")})`,
            `load(${luaStr(dir + "/user.lua")})`,
            "",
            "-- Submap kosong: dipakai menu settings saat merekam kombinasi tombol baru",
            "hl.define_submap(\"me-shell-capture\", function()",
            "    hl.bind(\"escape\", hl.dsp.submap(\"reset\"), { non_consuming = true })",
            "end)",
            "",
            "if #errs > 0 then",
            "    error(table.concat(errs, \"\\n\"), 0)",
            "end",
            ""
        ].join("\n");
    }

    function mainConf(): string {
        return [
            "# Dibuat oleh me-shell, ditulis ulang setiap shell start. Tambahkan di hyprland.conf:",
            `#   source = ${dir}/me-shell.conf`,
            "",
            "exec-once = qs -n -c me-shell",
            "",
            "# Aplikasi Electron/Chromium (VS Code, Discord, Brave) jalan native di Wayland, tidak buram lewat XWayland",
            "env = ELECTRON_OZONE_PLATFORM_HINT,auto",
            "",
            "misc {",
            "    allow_session_lock_restore = true",
            "}",
            "",
            `source = ${dir}/keybinds.conf`,
            `source = ${dir}/user.conf`,
            "",
            "# Submap kosong: dipakai menu settings saat merekam kombinasi tombol baru",
            "submap = me-shell-capture",
            "bindn = , escape, submap, reset",
            "submap = reset",
            ""
        ].join("\n");
    }

    // Tulis file hypr/ sesuai jenis config, lalu reload Hyprland kalau ada yang berubah
    function apply(): void {
        const note = "Keybind dan setting Hyprland milikmu sendiri. me-shell tidak pernah menimpa file ini.\n";
        if (Hypr.lua)
            sync(["write", "me-shell.lua", mainLua(), "write", "keybinds.lua", generateLua(), "keep", "user.lua", `-- ${note}`]);
        else
            sync(["write", "me-shell.conf", mainConf(), "write", "keybinds.conf", generate(), "keep", "user.conf", `# ${note}`]);
        dirty = false;
    }

    // Daftar [mode, nama, isi, ...]; "keep" = hanya dibuat kalau belum ada. Ditulis ke file sementara lalu
    // dipindah, supaya Hyprland tidak pernah membaca file setengah jadi. Tidak berubah = tidak reload.
    function sync(files: var): void {
        const script = `d=$1; shift; mkdir -p "$d" || exit 1; changed=0
while [ $# -ge 3 ]; do
    f="$d/$2"
    if [ "$1" = write ] || [ ! -e "$f" ]; then
        t=$(mktemp "$d/.tmp.XXXXXX") && printf %s "$3" > "$t"
        if cmp -s "$t" "$f"; then rm -f "$t"; else mv -f "$t" "$f"; changed=1; fi
    fi
    shift 3
done
[ $changed = 0 ] || hyprctl reload`;
        Quickshell.execDetached(["sh", "-c", script, "sh", dir, ...files]);
    }

    // Selama merekam, matikan keybind lain supaya tombolnya sampai ke shell
    function startCapture(): void {
        Hypr.submap("me-shell-capture");
    }

    function endCapture(): void {
        Hypr.submap("reset");
    }

    // Ubah event keyboard Qt jadi kombinasi Hyprland; null kalau cuma tombol modifier
    function comboOf(event: var): var {
        const k = event.key;
        if ([Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_AltGr].includes(k))
            return null;
        const mods = [];
        if (event.modifiers & Qt.MetaModifier)
            mods.push("SUPER");
        if (event.modifiers & Qt.ControlModifier)
            mods.push("CTRL");
        if (event.modifiers & Qt.AltModifier)
            mods.push("ALT");
        if (event.modifiers & Qt.ShiftModifier)
            mods.push("SHIFT");
        let key = "";
        if ((k >= Qt.Key_A && k <= Qt.Key_Z) || (k >= Qt.Key_0 && k <= Qt.Key_9))
            key = String.fromCharCode(k);
        else if (k >= Qt.Key_F1 && k <= Qt.Key_F12)
            key = `F${k - Qt.Key_F1 + 1}`;
        else
            key = ({
                    [Qt.Key_Space]: "SPACE",
                    [Qt.Key_Return]: "RETURN",
                    [Qt.Key_Tab]: "TAB",
                    [Qt.Key_Backspace]: "BACKSPACE",
                    [Qt.Key_Delete]: "DELETE",
                    [Qt.Key_Print]: "Print",
                    [Qt.Key_Left]: "LEFT",
                    [Qt.Key_Right]: "RIGHT",
                    [Qt.Key_Up]: "UP",
                    [Qt.Key_Down]: "DOWN",
                    [Qt.Key_Period]: "PERIOD",
                    [Qt.Key_Comma]: "COMMA",
                    [Qt.Key_Slash]: "SLASH"
                })[k] ?? event.text.toUpperCase();
        return key ? {
            mods: mods.join(" "),
            key
        } : null;
    }

    FileView {
        id: store

        path: `${Paths.config}/keybinds.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.loaded = true
        onLoadFailed: root.loaded = true

        JsonAdapter {
            id: adapter

            // { "<id>": { "mods": "SUPER", "key": "D" } }
            property var overrides: ({})
        }
    }

    // Dipanggil dari shell.qml saat start supaya file-file hypr/ selalu ada. Menunggu dua hal: jenis config
    // Hyprland pasti (kalau tidak, file yang ditulis bisa salah jenis) dan perubahan user selesai dibaca.
    function ensureFiles(): void {
        wanted = true;
    }

    property bool wanted: false
    property bool loaded: false
    readonly property bool canWrite: wanted && loaded && Hypr.ready
    onCanWriteChanged: {
        if (canWrite)
            apply();
    }
}
