import QtQuick

// Dasar semua elemen lockscreen dan widget desktop. Ukurannya dalam piksel layar 1080p; LockScene dan DesktopScene
// yang menskalakan.
Item {
    // Scope Lock (password, busy, failed, ...), atau tiruannya di editor
    property var lock
    property string variant: ""
    property string text: ""
    // Sisi tambatan: "left", "center", "right". Isi ikut rata ke sisi itu.
    property string align: "center"
    // Di editor elemen yang sedang kosong tetap terlihat, supaya bisa ditata
    property bool editing: false
    // Boleh mengubah data, misalnya mencentang tugas. Hanya di desktop; lockscreen harus dibuka dulu.
    property bool interactive: false
    // Desktop sedang tertutup window: berhenti bergerak dan membaca data, sampai terlihat lagi
    property bool paused: false
    // Lebar layar dalam satuan elemen ini, untuk yang membentang dari tepi ke tepi
    property real stageWidth: 1920

    // Tinggi elemen satu baris: sama dengan tombol ikon, jadi yang berjajar di satu baris kisi ikut sejajar
    readonly property int lineHeight: 32
    readonly property int textAlign: align === "left" ? Text.AlignLeft : align === "right" ? Text.AlignRight : Text.AlignHCenter

    // Posisi x anak selebar w supaya rata ke sisi tambatan
    function alignX(w: real): real {
        return align === "left" ? 0 : align === "right" ? width - w : (width - w) / 2;
    }
}
