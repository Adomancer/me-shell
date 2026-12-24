import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils
import "../../utils/Matrix.js" as Matrix

// Fokus: timer di kiri, tugas di kanan, pemakaian aplikasi hari ini di bawah timer.
Item {
    id: root

    property bool shown: false
    readonly property var report: {
        Usage.revision;
        Usage.today;
        return Usage.ready && Config.usageEnabled ? Usage.summary("today") : null;
    }
    readonly property var topApps: (report?.apps ?? []).slice().sort((a, b) => b.seconds - a.seconds).slice(0, 4)

    implicitWidth: 720
    // Cukup untuk isinya; daftar tugas yang panjang digulir
    implicitHeight: Math.max(left.implicitHeight, Math.min(560, 120 + Todo.items.length * 38))

    onShownChanged: {
        if (shown)
            input.forceActiveFocus();
    }

    ColumnLayout {
        id: left

        width: 320
        height: parent.height
        spacing: Appearance.spacing.large

        Card {
            Layout.fillWidth: true
            spacing: Appearance.spacing.large

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: Focus.mode === "idle" ? I18n.tr("Siap mulai") : Focus.running ? Focus.label : I18n.tr("%1, dijeda", Focus.label)
                color: Appearance.colors.textDim
            }

            MatrixDisplay {
                Layout.alignment: Qt.AlignHCenter
                pitch: Focus.text.length > 5 ? 6 : 8
                duration: Appearance.anim.durations.normal
                color: Focus.running || Focus.mode === "idle" ? Appearance.colors.text : Appearance.colors.textDim
                frame: Matrix.text(Focus.text)
            }

            Meter {
                Layout.fillWidth: true
                opacity: Focus.countdown ? 1 : 0
                value: Focus.progress
                fillColor: Appearance.colors.primary
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Appearance.spacing.small

                TextButton {
                    type: "filled"
                    icon: Focus.running ? "pause" : "play_arrow"
                    text: Focus.running ? I18n.tr("Jeda") : Focus.mode === "idle" ? I18n.tr("Mulai") : I18n.tr("Lanjut")
                    onClicked: Focus.toggle()
                }

                TextButton {
                    visible: Focus.mode !== "idle"
                    text: I18n.tr("Berhenti")
                    onClicked: Focus.stop()
                }

                TextButton {
                    visible: Focus.mode === "idle"
                    text: "Stopwatch"
                    onClicked: Focus.startStopwatch()
                }

                TextButton {
                    visible: Focus.mode === "idle" || Focus.mode === "focus"
                    text: I18n.tr("Istirahat")
                    onClicked: Focus.startBreak()
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Heading {
                Layout.fillWidth: true
                text: root.report?.total > 0 ? I18n.tr("Hari ini %1", Usage.formatDuration(root.report.total)) : I18n.tr("Pemakaian aplikasi")
            }

            TextButton {
                Layout.rightMargin: -Appearance.padding.normal
                type: "text"
                text: I18n.tr("Riwayat")
                onClicked: DrawerState.open("usage")
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Appearance.spacing.normal

            Repeater {
                model: root.topApps

                RowLayout {
                    id: app

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: Appearance.spacing.normal

                    AppIcon {
                        size: 20
                        icon: app.modelData.icon ?? ""
                    }

                    StyledText {
                        Layout.preferredWidth: 110
                        text: app.modelData.name
                        elide: Text.ElideRight
                    }

                    Meter {
                        Layout.fillWidth: true
                        value: app.modelData.seconds / Math.max(1, root.topApps[0].seconds)
                    }

                    StyledText {
                        Layout.preferredWidth: 64
                        horizontalAlignment: Text.AlignRight
                        text: Usage.formatDuration(app.modelData.seconds)
                        color: Appearance.colors.textDim
                    }
                }
            }

            Caption {
                visible: root.topApps.length === 0
                text: Config.usageEnabled ? I18n.tr("Belum ada yang tercatat hari ini") : I18n.tr("Pencatatan dimatikan di pengaturan")
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }

    ColumnLayout {
        anchors.left: left.right
        anchors.leftMargin: Appearance.spacing.huge
        anchors.right: parent.right
        height: parent.height
        spacing: Appearance.spacing.normal

        RowLayout {
            Layout.fillWidth: true

            Heading {
                Layout.fillWidth: true
                text: Todo.pending > 0 ? I18n.tr("%1 tugas", Todo.pending) : I18n.tr("Tugas")
            }

            TextButton {
                Layout.rightMargin: -Appearance.padding.normal
                visible: Todo.items.length > Todo.pending
                type: "text"
                text: I18n.tr("Hapus yang selesai")
                onClicked: Todo.clearDone()
            }
        }

        StyledRect {
            Layout.fillWidth: true
            implicitHeight: 40
            radius: Appearance.radius.normal
            color: Appearance.colors.surfaceContainer

            TextInput {
                id: input

                function submit(): void {
                    Todo.add(text);
                    text = "";
                }

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Appearance.padding.normal
                anchors.verticalCenter: parent.verticalCenter
                focus: true
                color: Appearance.colors.text
                font.family: Appearance.font.family.sans
                font.pixelSize: Appearance.font.size.normal
                selectionColor: Appearance.colors.primary
                selectedTextColor: Appearance.colors.primaryText
                clip: true
                Keys.onReturnPressed: submit()
                Keys.onEnterPressed: submit()

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === ""
                    text: I18n.tr("Tulis tugas, Enter untuk menambah")
                    color: Appearance.colors.outline
                }
            }
        }

        ListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel {
                values: Todo.items
                objectProp: "id"
            }

            delegate: TaskRow {
                required property var modelData

                width: ListView.view.width
                task: modelData
            }
        }
    }
}
