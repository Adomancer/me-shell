import QtQuick
import qs.components
import qs.services
import qs.utils

// Kolom password lockscreen. Ketikannya ditangkap TextInput tersembunyi di LockSurface; di sini hanya
// tampil sebagai titik, dan pesan salah/memeriksa di bawahnya.
Column {
    id: root

    property var lock
    // Tanpa kotak: hanya titik-titiknya
    property bool bare: false
    // Sisi tempat tulisan dan titiknya rata kalau tanpa kotak
    property string align: "center"
    readonly property string password: lock?.password ?? ""
    readonly property bool busy: lock?.busy ?? false
    readonly property bool failed: (lock?.failed ?? false) && !busy && password === ""
    readonly property real boxHeight: box.height

    // Isi kotak rata tengah; tanpa kotak ikut sisi tambatannya
    function alignX(w: real): real {
        return !bare || align === "center" ? (box.width - w) / 2 : align === "left" ? 0 : box.width - w;
    }

    spacing: Appearance.spacing.normal

    Connections {
        target: root.lock

        // Percobaan kedua yang salah tidak mengubah failed, jadi yang dipantau adalah selesainya pemeriksaan
        function onBusyChanged(): void {
            if (!root.lock.busy && root.lock.failed)
                shake.restart();
        }
    }

    StyledRect {
        id: box

        property real shakeX: 0

        width: 300
        height: 48
        radius: height / 2
        color: root.bare ? "transparent" : root.failed ? Appearance.alpha(Appearance.colors.errorContainer, 0.7) : Appearance.alpha(Appearance.colors.surfaceContainerHigh, 0.75)

        transform: Translate {
            x: box.shakeX
        }

        SequentialAnimation {
            id: shake

            Anim {
                target: box
                property: "shakeX"
                to: 10
                duration: 50
            }
            Anim {
                target: box
                property: "shakeX"
                to: -8
                duration: 70
            }
            Anim {
                target: box
                property: "shakeX"
                to: 0
                duration: 120
            }
        }

        // Satu titik per karakter, bertambah dari tengah
        ListView {
            x: root.alignX(width)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(contentWidth, parent.width - (root.bare ? 0 : 48))
            height: 10
            orientation: ListView.Horizontal
            spacing: 6
            interactive: false
            clip: true
            model: root.password.length
            opacity: root.busy ? 0.4 : 1
            onCountChanged: positionViewAtEnd()

            delegate: Rectangle {
                width: 10
                height: 10
                radius: 5
                color: Appearance.colors.text
            }
        }

        StyledText {
            x: root.alignX(width)
            anchors.verticalCenter: parent.verticalCenter
            visible: root.password === ""
            text: root.lock?.unlocking ? I18n.tr("Selamat datang") : root.failed ? (root.lock.message || I18n.tr("Password salah")) : "Password"
            color: !root.failed ? Appearance.colors.textDim : root.bare ? Appearance.colors.error : Appearance.colors.errorContainerText
        }
    }

    StyledText {
        x: root.alignX(width)
        opacity: Keyboard.capsLock || root.busy ? 1 : 0
        text: root.busy ? I18n.tr("Memeriksa...") : I18n.tr("Caps Lock menyala")
        color: Appearance.colors.text
    }
}
