import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils
import "../../utils/Matrix.js" as Matrix
import "../../utils/WeatherIcons.js" as WeatherIcons

// Hari ini: tanggal dan kalender di kiri, cuaca dan tugas berikutnya di kanan.
Item {
    id: root

    property bool shown: false
    readonly property var nextTasks: Todo.items.filter(t => !t.done).slice(0, 3)

    function dayName(date: string, index: int): string {
        if (index === 0)
            return I18n.tr("Hari ini");
        const [y, m, d] = date.split("-").map(Number);
        return new Date(y, m - 1, d).toLocaleDateString(Time.locale, "dddd");
    }

    implicitWidth: 680
    implicitHeight: Math.max(left.implicitHeight, right.implicitHeight)

    onShownChanged: {
        if (shown)
            calendar.reset();
    }

    ColumnLayout {
        id: left

        width: 300
        spacing: Appearance.spacing.large

        StyledText {
            Layout.fillWidth: true
            text: Time.date.toLocaleString(Time.locale, "dddd, d MMMM")
            font.pixelSize: Appearance.font.size.large
            font.weight: Font.Medium
        }

        Calendar {
            id: calendar

            Layout.fillWidth: true
        }
    }

    ColumnLayout {
        id: right

        anchors.right: parent.right
        width: root.width - left.width - Appearance.spacing.huge
        spacing: Appearance.spacing.large

        Card {
            Layout.fillWidth: true
            spacing: Appearance.spacing.large

            RowLayout {
                Layout.fillWidth: true
                spacing: Appearance.spacing.large

                MatrixDisplay {
                    pitch: 6
                    frame: Matrix.text(Weather.available ? `${Weather.temp}°` : "--")
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: Weather.available ? Weather.description : I18n.tr("Cuaca belum tersedia")
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }

                    Caption {
                        Layout.fillWidth: true
                        text: Weather.available ? Weather.location : I18n.tr("Butuh koneksi internet")
                        elide: Text.ElideRight
                    }
                }

                MaterialIcon {
                    visible: Weather.available
                    text: WeatherIcons.get(Weather.kind)
                    font.pixelSize: 36
                }
            }

            Caption {
                Layout.fillWidth: true
                visible: Weather.available
                text: I18n.tr("Terasa %1°, kelembapan %2%, angin %3 km/jam", Weather.feelsLike, Weather.humidity, Weather.wind)
                wrapMode: Text.Wrap
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: Weather.available
                spacing: Appearance.spacing.small

                Repeater {
                    model: Weather.forecast

                    RowLayout {
                        id: day

                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        spacing: Appearance.spacing.normal

                        StyledText {
                            Layout.fillWidth: true
                            text: root.dayName(day.modelData.date, day.index)
                        }

                        MaterialIcon {
                            text: WeatherIcons.get(day.modelData.kind)
                            color: Appearance.colors.textDim
                        }

                        StyledText {
                            Layout.preferredWidth: 32
                            horizontalAlignment: Text.AlignRight
                            text: `${day.modelData.max}°`
                        }

                        StyledText {
                            Layout.preferredWidth: 32
                            horizontalAlignment: Text.AlignRight
                            text: `${day.modelData.min}°`
                            color: Appearance.colors.textDim
                        }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            RowLayout {
                Layout.fillWidth: true

                Heading {
                    Layout.fillWidth: true
                    text: I18n.tr("Tugas")
                }

                TextButton {
                    Layout.rightMargin: -Appearance.padding.normal
                    type: "text"
                    text: Todo.pending > 3 ? I18n.tr("Lihat semua (%1)", Todo.pending) : I18n.tr("Buka Fokus")
                    onClicked: DrawerState.open("focus")
                }
            }

            Repeater {
                model: root.nextTasks

                TaskRow {
                    required property var modelData

                    Layout.fillWidth: true
                    task: modelData
                    removable: false
                }
            }

            Caption {
                visible: Todo.pending === 0
                text: I18n.tr("Tidak ada tugas yang menunggu")
            }
        }
    }
}
