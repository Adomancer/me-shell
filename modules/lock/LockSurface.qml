import QtQuick
import qs.components
import qs.utils
import "../../utils/LockLayout.js" as LockLayout

// Satu layar terkunci: menangkap ketikan password dan menganimasikan LockScene. Input password sengaja ada di
// sini, bukan di elemen password, jadi layar tetap bisa dibuka apa pun isi tata letaknya.
Item {
    id: root

    required property var lock
    // 0 = baru muncul / sedang membuka, 1 = tampil penuh
    property real reveal: 0
    readonly property real shown: lock.unlocking ? 0 : reveal

    Component.onCompleted: reveal = 1

    Behavior on reveal {
        Anim {
            duration: Appearance.anim.durations.extraLarge
            easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
        }
    }

    LockScene {
        anchors.fill: parent
        lock: root.lock
        shown: root.shown
        layout: LockLayout.normalize(Config.lockLayout)
    }

    // Input tersembunyi; yang tampil adalah titik-titik di kolom password
    TextInput {
        id: input

        opacity: 0
        focus: true
        enabled: !root.lock.busy
        echoMode: TextInput.Password
        onTextChanged: root.lock.password = text
        Keys.onReturnPressed: root.lock.submit()
        Keys.onEnterPressed: root.lock.submit()
        Component.onCompleted: forceActiveFocus()
    }

    Connections {
        target: root.lock

        function onPasswordChanged(): void {
            if (root.lock.password === "")
                input.text = "";
        }
    }
}
