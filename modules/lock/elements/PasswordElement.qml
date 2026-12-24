import QtQuick
import qs.modules.lock

LockElement {
    id: root

    implicitWidth: field.implicitWidth
    // Pesan di bawah kolom tidak ikut dihitung, supaya kolomnya tidak bergeser
    implicitHeight: field.boxHeight

    PasswordField {
        id: field

        lock: root.lock
        bare: root.variant === "bare"
        align: root.align
    }
}
