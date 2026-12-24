import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils
import "labels.js" as Labels

// Daftar keybind (SUPER + /, ide dari cheatsheet end-4). Diambil dari `hyprctl binds -j`, jadi keybind milik
// user ikut tampil. Namanya dari description bind itu, atau dari jenis aksinya kalau tidak ada.
Item {
    id: root

    property bool shown: false
    property real progress: shown ? 1 : 0
    // { shell: [{ keys, label }], hypr: [...] }
    readonly property var groups: Labels.build(bindList, Keybinds.labels, I18n.tr)
    // Keluaran `hyprctl binds -j`
    property var bindList: []
    implicitWidth: 900
    implicitHeight: 580
    // Ukuran 0 saat tertutup supaya keluar dari mask input
    width: progress > 0 ? implicitWidth : 0
    height: progress > 0 ? implicitHeight : 0
    visible: progress > 0
    opacity: progress
    scale: 0.97 + progress * 0.03

    onShownChanged: {
        if (shown) {
            binds.running = true;
            body.forceActiveFocus();
        }
    }

    Behavior on progress {
        Anim {
            duration: root.shown ? Appearance.anim.durations.normal : Appearance.anim.durations.small
            easing.bezierCurve: root.shown ? Appearance.anim.curves.emphasizedDecel : Appearance.anim.curves.emphasizedAccel
        }
    }

    Process {
        id: binds

        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.bindList = JSON.parse(text);
                } catch (e) {
                    console.warn("cheatsheet:", e);
                }
            }
        }
    }

    // Satu baris: tuts lalu nama aksi
    component BindRow: RowLayout {
        id: row

        required property var modelData

        width: ListView.view?.width ?? parent.width
        spacing: Appearance.spacing.normal

        Row {
            Layout.preferredWidth: 170
            spacing: 4

            Repeater {
                model: row.modelData.keys

                StyledRect {
                    required property string modelData

                    implicitWidth: Math.max(22, keyText.implicitWidth + 12)
                    implicitHeight: 22
                    radius: Appearance.radius.small
                    color: Appearance.colors.surfaceContainerHigh

                    StyledText {
                        id: keyText

                        anchors.centerIn: parent
                        text: parent.modelData
                        font.pixelSize: Appearance.font.size.small
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: row.modelData.label
            elide: Text.ElideRight
        }
    }

    // Satu kolom: judul + daftar yang bisa digulir
    component Section: ColumnLayout {
        id: section

        property string title
        property var rows: []

        spacing: Appearance.spacing.normal

        StyledText {
            text: section.title
            color: Appearance.colors.textDim
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Appearance.spacing.small
            boundsBehavior: Flickable.StopAtBounds
            model: section.rows
            delegate: BindRow {}
        }
    }

    StyledRect {
        id: bg

        anchors.fill: parent
        radius: Appearance.radius.large
        color: Appearance.colors.surface
    }

    ColumnLayout {
        id: body

        anchors.fill: parent
        anchors.margins: Appearance.padding.large
        spacing: Appearance.spacing.large
        focus: true
        Keys.onEscapePressed: DrawerState.close()

        StyledText {
            text: I18n.tr("Keybind")
            font.pixelSize: Appearance.font.size.large
            font.weight: Font.Medium
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Appearance.spacing.huge

            Section {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                title: "Shell"
                rows: root.groups.shell
            }

            Section {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                title: I18n.tr("Window dan aplikasi")
                rows: root.groups.hypr
            }
        }
    }
}
