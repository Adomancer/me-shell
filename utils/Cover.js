// Apakah window di sebuah workspace menutupi desktop. Murni JS supaya bisa dites dengan node (tests/cover.test.cjs).

// Bagian layar yang harus tertutup. Sisanya bar, bingkai, dan celah antar window.
const ENOUGH = 0.8;

// windows = objek window dari Hyprland (at, size, floating, hidden); screen = { x, y, width, height } dalam koordinat yang
// sama. Window tiled tidak saling menindih, jadi luasnya cukup dijumlah. Yang floating tidak dihitung: biasanya sebentar,
// dan desktop di sekelilingnya masih dilihat.
function covered(windows, screen) {
    const whole = screen.width * screen.height;
    if (!(whole > 0))
        return false;
    let area = 0;
    for (const w of windows) {
        if (!w || !w.at || !w.size || w.floating || w.hidden)
            continue;
        const width = Math.min(w.at[0] + w.size[0], screen.x + screen.width) - Math.max(w.at[0], screen.x);
        const height = Math.min(w.at[1] + w.size[1], screen.y + screen.height) - Math.max(w.at[1], screen.y);
        area += Math.max(0, width) * Math.max(0, height);
    }
    return area >= whole * ENOUGH;
}
