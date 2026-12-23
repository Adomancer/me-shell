import QtQuick

// Dasar semua elemen lockscreen. Ukurannya dalam piksel layar 1080p; LockScene yang menskalakan.
Item {
    // Scope Lock (password, busy, failed, ...), atau tiruannya di editor
    property var lock
    property string variant: ""
    property string text: ""
    // Sisi tambatan: "left", "center", "right". Isi ikut rata ke sisi itu.
    property string align: "center"
    // Di editor elemen yang sedang kosong tetap terlihat, supaya bisa ditata
    property bool editing: false

    // Tinggi elemen satu baris: sama dengan tombol ikon, jadi yang berjajar di satu baris kisi ikut sejajar
    readonly property int lineHeight: 32
    readonly property int textAlign: align === "left" ? Text.AlignLeft : align === "right" ? Text.AlignRight : Text.AlignHCenter

    // Posisi x anak selebar w supaya rata ke sisi tambatan
    function alignX(w: real): real {
        return align === "left" ? 0 : align === "right" ? width - w : (width - w) / 2;
    }
}
