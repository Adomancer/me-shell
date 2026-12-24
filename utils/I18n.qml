pragma Singleton

import Quickshell
import QtQuick
import qs.utils
import "translations/en.js" as English

// Bahasa antarmuka. Teks di kode ditulis dalam bahasa Indonesia dan sekaligus menjadi kunci terjemahannya:
//   I18n.tr("Sisa %1", Battery.timeLeftText)
// Bahasa baru: tambah satu file di translations/, lalu daftarkan di languages dan catalogs.
Singleton {
    id: root

    // Nama bahasa ditulis dalam bahasanya sendiri supaya selalu bisa dikenali
    readonly property var languages: ({
            id: "Indonesia",
            en: "English"
        })
    readonly property var catalogs: ({
            en: English.TEXT
        })
    readonly property string language: languages[Config.language] ? Config.language : "id"

    // Teks yang tidak ada di katalog (nama aplikasi, keybind buatan user) dikembalikan apa adanya.
    // Terjemahan berbentuk [tunggal, jamak] dipilih dari nilai %1.
    function tr(text: string, ...args): string {
        const found = catalogs[language]?.[text] ?? text;
        const picked = Array.isArray(found) ? found[Number(args[0]) === 1 ? 0 : 1] : found;
        return args.length === 0 ? picked : picked.replace(/%(\d)/g, (m, n) => args[n - 1] ?? m);
    }

    // Angka pecahan: "1,5" dalam bahasa Indonesia, "1.5" dalam bahasa Inggris
    function decimal(value: var): string {
        return language === "id" ? String(value).replace(".", ",") : String(value);
    }
}
