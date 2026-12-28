pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.utils

// Config user dari ~/.config/me-shell/config.json (opsional, auto-reload).
// Kalau file tidak ada, nilai default di JsonAdapter yang dipakai. Menu settings menulis lewat set().
Singleton {
    id: root

    // Usage must not track or prune history before persisted privacy settings are loaded.
    property bool ready: false

    readonly property string language: adapter.language
    readonly property int barHeight: adapter.barHeight
    readonly property bool barShowTray: adapter.barShowTray
    readonly property string clockFormat: adapter.clockFormat
    readonly property string fontFamily: adapter.fontFamily
    readonly property string fontSans: adapter.fontSans
    readonly property bool frameEnabled: adapter.frameEnabled
    readonly property int frameThickness: adapter.frameThickness
    readonly property int workspaces: adapter.workspaces
    readonly property string wallpaperDir: Paths.expand(adapter.wallpaperDir)
    readonly property bool renderWallpaper: adapter.renderWallpaper
    readonly property string colorMode: adapter.colorMode
    readonly property bool crtShader: adapter.crtShader
    readonly property string animSpeed: adapter.animSpeed
    readonly property int launcherMaxResults: adapter.launcherMaxResults
    readonly property bool monoIcons: adapter.monoIcons
    readonly property string weatherLocation: adapter.weatherLocation
    readonly property int notifTimeout: adapter.notifTimeout
    readonly property bool cavaEnabled: adapter.cavaEnabled
    readonly property bool barShowMedia: adapter.barShowMedia
    readonly property bool barPopouts: adapter.barPopouts
    readonly property bool barApps: adapter.barApps
    readonly property bool barLine: adapter.barLine
    readonly property bool hoverOpen: adapter.hoverOpen
    readonly property int idleLockMinutes: adapter.idleLockMinutes
    readonly property int idleScreenOffMinutes: adapter.idleScreenOffMinutes
    readonly property int idleSuspendMinutes: adapter.idleSuspendMinutes
    readonly property int nightLightTemp: adapter.nightLightTemp
    readonly property string screenshotDir: Paths.expand(adapter.screenshotDir)
    readonly property string recordingDir: Paths.expand(adapter.recordingDir)
    readonly property bool recordAudio: adapter.recordAudio
    readonly property bool clipboardHistory: adapter.clipboardHistory
    readonly property bool desktopWidgets: adapter.desktopWidgets
    readonly property var desktopLayout: adapter.desktopLayout
    readonly property bool desktopPause: adapter.desktopPause
    readonly property bool desktopClock: adapter.desktopClock
    readonly property string desktopClockPosition: adapter.desktopClockPosition
    readonly property bool desktopVisualizer: adapter.desktopVisualizer
    readonly property bool desktopLyrics: adapter.desktopLyrics
    readonly property var lockLayout: adapter.lockLayout
    readonly property real lockBlur: adapter.lockBlur
    readonly property real lockDim: adapter.lockDim
    readonly property string lockWallpaper: adapter.lockWallpaper ? Paths.expand(adapter.lockWallpaper) : ""
    readonly property bool notifsInFullscreen: adapter.notifsInFullscreen
    readonly property bool idleInhibitMedia: adapter.idleInhibitMedia
    readonly property bool updateCheck: adapter.updateCheck
    readonly property int focusMinutes: adapter.focusMinutes
    readonly property int breakMinutes: adapter.breakMinutes
    readonly property bool lyricsEnabled: adapter.lyricsEnabled
    readonly property bool lyricsWords: adapter.lyricsWords
    readonly property bool lyricsRomanize: adapter.lyricsRomanize
    readonly property bool usageEnabled: adapter.usageEnabled
    readonly property int usageIdleMinutes: adapter.usageIdleMinutes
    readonly property int usageRetentionDays: adapter.usageRetentionDays
    readonly property var usageExcludedApps: Array.isArray(adapter.usageExcludedApps) ? adapter.usageExcludedApps : []
    readonly property bool usageMediaAware: adapter.usageMediaAware
    readonly property var usageAppCategories: adapter.usageAppCategories !== null && typeof adapter.usageAppCategories === "object" && !Array.isArray(adapter.usageAppCategories) ? adapter.usageAppCategories : ({})

    // Ubah satu setting lalu simpan ke config.json
    function set(key: string, value: var): void {
        adapter[key] = value;
        file.writeAdapter();
    }

    // Nilai apa adanya (misalnya wallpaperDir sebelum "~" di-expand), untuk ditampilkan di settings
    function raw(key: string): var {
        return adapter[key];
    }

    FileView {
        id: file

        path: `${Paths.config}/config.json`
        watchChanges: true
        onFileChanged: {
            root.ready = false;
            reload();
        }
        onLoaded: Qt.callLater(() => {
            // Wait until JsonAdapter has applied every field, not just its first change.
            try {
                const data = JSON.parse(file.text());
                root.ready = data !== null && typeof data === "object" && !Array.isArray(data);
            } catch (error) {
                root.ready = false;
            }
        })
        onLoadFailed: error => root.ready = error === FileViewError.FileNotFound

        JsonAdapter {
            id: adapter

            // "id" atau "en"; daftarnya di utils/I18n.qml
            property string language: "id"
            property int barHeight: 36
            property bool barShowTray: true
            property string clockFormat: "hh:mm"
            // Font untuk kode (perintah, path); teks biasa memakai fontSans
            property string fontFamily: "Space Mono"
            property string fontSans: "Space Grotesk"
            // Bingkai di sekeliling layar tempat drawer menempel
            property bool frameEnabled: false
            property int frameThickness: 8
            property int workspaces: 5
            property string wallpaperDir: "~/Pictures/Wallpapers"
            property bool renderWallpaper: true
            property string colorMode: "dark"
            property bool crtShader: false
            // "cepat", "normal", "lambat"
            property string animSpeed: "normal"
            property int launcherMaxResults: 8
            // Ikon aplikasi abu-abu di semua tempat, berwarna saat dipilih/aktif
            property bool monoIcons: true
            // Kosong = otomatis dari IP. Contoh: "Jakarta"
            property string weatherLocation: ""
            // Detik sebelum popup notifikasi hilang
            property int notifTimeout: 5
            property bool cavaEnabled: true
            // Cover lagu yang diputar di sebelah jam
            property bool barShowMedia: true
            // Popout saat kursor di atas ikon bar
            property bool barPopouts: true
            // Ikon aplikasi dan judul window di workspace; mati = titik saja
            property bool barApps: true
            // Skala dengan jarum di tepi bawah bar: jam sekarang, posisi lagu, timer, atau volume
            property bool barLine: true
            // Buka drawer dengan menyentuh tepi/pojok layar
            property bool hoverOpen: true
            // Menit diam sebelum aksi idle; 0 = mati
            property int idleLockMinutes: 10
            property int idleScreenOffMinutes: 15
            property int idleSuspendMinutes: 0
            // Kelvin untuk lampu malam (hyprsunset)
            property int nightLightTemp: 4000
            property string screenshotDir: "~/Pictures/Screenshots"
            property string recordingDir: "~/Videos/Recordings"
            property bool recordAudio: false
            // Riwayat clipboard lewat cliphist
            property bool clipboardHistory: true
            // Widget di atas wallpaper; bentuk daftarnya dijelaskan di utils/DesktopLayout.js
            property bool desktopWidgets: false
            property var desktopLayout: []
            // Visualizer, lirik, dan sensor di desktop berhenti selama window menutupinya
            property bool desktopPause: true
            // Setting lama, hanya dibaca untuk dipindahkan ke desktopLayout (services/DesktopWidgets.qml)
            property bool desktopClock: false
            property string desktopClockPosition: "kiri bawah"
            property bool desktopVisualizer: false
            property bool desktopLyrics: false
            // Elemen lockscreen; kosong = gaya "Tenang". Bentuknya dijelaskan di utils/LockLayout.js
            property var lockLayout: []
            // 0..1
            property real lockBlur: 1
            property real lockDim: 0.5
            // Kosong = ikut wallpaper desktop
            property string lockWallpaper: ""
            // Popup notifikasi tetap muncul di atas window fullscreen (kritis selalu muncul)
            property bool notifsInFullscreen: false
            // Jangan kunci/matikan layar selama ada lagu atau video yang diputar
            property bool idleInhibitMedia: true
            // Cek update paket (dnf/pacman) tiap jam
            property bool updateCheck: true
            // Pomodoro: menit fokus dan istirahat
            property int focusMinutes: 25
            property int breakMinutes: 5
            // Lirik tersinkron dari lrclib.net di panel Musik
            property bool lyricsEnabled: true
            // Waktu per kata dari NetEase (music.163.com)
            property bool lyricsWords: true
            // Lirik beraksara lain ditulis dengan huruf latin (mecab untuk Jepang, uconv untuk yang lain)
            property bool lyricsRomanize: true
            // Hanya aplikasi yang fokus; tidak menyimpan judul jendela atau URL.
            property bool usageEnabled: true
            property int usageIdleMinutes: 2
            property int usageRetentionDays: 90
            property var usageExcludedApps: []
            property bool usageMediaAware: false
            // ID aplikasi -> kategori; tidak mengubah riwayat durasi yang tersimpan.
            property var usageAppCategories: ({})
        }
    }
}
