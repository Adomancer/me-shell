import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

// Klik Ubah lalu tekan kombinasi baru. Selama merekam, keybind Hyprland lain dimatikan (submap).
ColumnLayout {
    id: root

    property int capturing: -1
    readonly property string ext: Hypr.lua ? "lua" : "conf"

    function startCapture(i: int): void {
        capturing = i;
        Keybinds.startCapture();
        catcher.forceActiveFocus();
    }

    function stopCapture(): void {
        if (capturing < 0)
            return;
        capturing = -1;
        Keybinds.endCapture();
    }

    spacing: 2

    Component.onDestruction: stopCapture()

    // Penangkap tombol selama merekam
    Item {
        id: catcher

        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Escape) {
                root.stopCapture();
                return;
            }
            const combo = Keybinds.comboOf(event);
            if (!combo)
                return;
            Keybinds.setBind(Keybinds.binds[root.capturing].id, combo.mods, combo.key);
            root.stopCapture();
        }
    }

    Repeater {
        model: Keybinds.binds

        SettingRow {
            id: row

            required property var modelData
            required property int index
            readonly property bool isCapturing: root.capturing === index

            label: I18n.tr(modelData.label)

            Row {
                spacing: Appearance.spacing.large

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Repeater {
                        model: row.isCapturing ? [I18n.tr("Tekan tombol...")] : [...row.modelData.mods.split(" ").filter(m => m), row.modelData.key]

                        // Tutup tombol keyboard
                        StyledRect {
                            required property string modelData

                            implicitWidth: Math.max(implicitHeight, cap.implicitWidth + 14)
                            implicitHeight: 28
                            radius: Appearance.radius.small
                            color: row.isCapturing ? Appearance.colors.primaryContainer : Appearance.colors.surfaceContainerHighest

                            StyledText {
                                id: cap

                                anchors.centerIn: parent
                                text: parent.modelData
                                color: row.isCapturing ? Appearance.colors.primaryContainerText : Appearance.colors.text
                                font.pixelSize: Appearance.font.size.smaller
                            }
                        }
                    }
                }

                TextButton {
                    anchors.verticalCenter: parent.verticalCenter
                    type: row.isCapturing ? "filled" : "tonal"
                    text: row.isCapturing ? I18n.tr("Batal") : I18n.tr("Ubah")
                    onClicked: {
                        if (row.isCapturing)
                            root.stopCapture();
                        else
                            root.startCapture(row.index);
                    }
                }
            }
        }
    }

    SettingSection {
        title: I18n.tr("File keybind")
    }

    StyledRect {
        Layout.fillWidth: true
        Layout.topMargin: Appearance.spacing.normal
        implicitHeight: files.implicitHeight + Appearance.spacing.large * 2
        radius: Appearance.radius.normal
        color: Appearance.colors.surfaceContainer

        StyledText {
            id: files

            anchors.fill: parent
            anchors.margins: Appearance.spacing.large
            textFormat: Text.PlainText
            color: Appearance.colors.textDim
            font.pixelSize: Appearance.font.size.small
            wrapMode: Text.Wrap
            text: I18n.tr("Keybind di atas ditulis ke %1/keybinds.%2. Untuk keybind buatanmu sendiri, pakai user.%3 di folder yang sama; file itu tidak pernah ditimpa.", Keybinds.dir, root.ext, root.ext)
        }
    }

    RowLayout {
        Layout.topMargin: Appearance.spacing.large

        TextButton {
            icon: "restart_alt"
            text: I18n.tr("Reset ke default")
            onClicked: Keybinds.resetAll()
        }
    }
}
