.pragma library

// Nama aksi Hyprland untuk daftar keybind. Kunci = nama dispatcher config Lua ("HL.Dispatcher(focus)") dan
// config lama ("movefocus").
const LABELS = {
    close: "Tutup window",
    kill: "Paksa tutup window",
    float: "Window mengambang",
    fullscreen: "Layar penuh",
    fullscreen_state: "Layar penuh",
    focus: "Pindah fokus",
    move: "Pindah window",
    swap: "Tukar window",
    resize: "Ubah ukuran window",
    drag: "Seret window",
    pseudo: "Pseudotile",
    pin: "Sematkan window",
    center: "Tengahkan window",
    toggle_special: "Workspace spesial",
    exit: "Keluar dari Hyprland",
    exec_cmd: "Jalankan perintah",
    killactive: "Tutup window",
    forcekillactive: "Paksa tutup window",
    togglefloating: "Window mengambang",
    fullscreenstate: "Layar penuh",
    togglesplit: "Ganti arah split",
    centerwindow: "Tengahkan window",
    movefocus: "Pindah fokus",
    movewindow: "Pindah window",
    swapwindow: "Tukar window",
    resizewindow: "Ubah ukuran window",
    resizeactive: "Ubah ukuran window",
    workspace: "Ke workspace",
    movetoworkspace: "Pindah window ke workspace",
    movetoworkspacesilent: "Kirim window ke workspace",
    togglespecialworkspace: "Workspace spesial",
    togglegroup: "Grup window",
    changegroupactive: "Ganti tab grup",
    exec: "Jalankan perintah"
};

const KEYS = {
    "mouse:272": "Klik kiri",
    "mouse:273": "Klik kanan",
    "mouse:274": "Klik tengah",
    slash: "/",
    period: ".",
    comma: ",",
    return: "Enter",
    tab: "Tab",
    space: "Spasi",
    print: "PrtSc",
    left: "←",
    right: "→",
    up: "↑",
    down: "↓"
};

const ARROWS = ["left", "right", "up", "down"];

function mods(mask) {
    return [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]].filter(m => mask & m[0]).map(m => m[1]);
}

function keyName(key) {
    return KEYS[key.toLowerCase()] || (key.length === 1 ? key.toUpperCase() : key);
}

// "HL.Dispatcher(focus)" -> "focus"
function dispatcher(name) {
    const m = name.match(/^HL\.Dispatcher\((.*)\)$/);
    return m ? m[1] : name;
}

// Nama aksi milik me-shell, kalau bind ini miliknya. Format hyprland.conf menghapus koma dari description.
function shellLabel(bind, shellLabels) {
    const plain = s => s.replace(/,/g, "");
    return bind.description ? shellLabels.find(l => plain(l) === plain(bind.description)) : undefined;
}

function label(bind, tr) {
    if (bind.description)
        return bind.description;
    const name = dispatcher(bind.dispatcher);
    if (name === "exec")
        return tr("Jalankan %1", bind.arg.split(" ")[0].split("/").pop());
    if (name === "mouse")
        return LABELS[bind.arg] || bind.arg;
    return LABELS[name] || name;
}

// Daftar siap tampil: { shell: [{ keys, label }], hypr: [...] }. shellLabels = nama aksi milik me-shell,
// tr = penerjemah (I18n.tr).
// Tombol angka dan tombol panah dengan aksi yang sama diringkas jadi satu baris.
function build(binds, shellLabels, tr) {
    const out = { shell: [], hypr: [] };
    const merged = {};
    for (const b of binds) {
        if (b.submap || b.non_consuming || b.key.startsWith("XF86"))
            continue;
        const own = shellLabel(b, shellLabels);
        const text = own || label(b, tr);
        const digit = /^\d$/.test(b.key);
        const arrow = ARROWS.includes(b.key.toLowerCase());
        const row = {
            keys: [...mods(b.modmask), tr(keyName(b.key))],
            label: tr(digit ? text.replace(/\s*\d+$/, "") : text)
        };
        const group = own || (b.arg || "").includes("ipc call") ? out.shell : out.hypr;
        if (digit || arrow) {
            const id = `${b.modmask}/${digit}/${row.label}`;
            if (merged[id]) {
                merged[id].keys[merged[id].keys.length - 1] = tr(digit ? "Angka" : "Panah");
                continue;
            }
            merged[id] = row;
        }
        group.push(row);
    }
    return out;
}
