import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils
import "../../utils/WeatherIcons.js" as WeatherIcons

// Hari ini: tanggal dan cuaca di atas wallpaper, lalu kalender di kiri, prakiraan dan tugas berikutnya di kanan.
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
    implicitHeight: banner.height + Appearance.spacing.large + Math.max(calendar.implicitHeight, right.implicitHeight)

    onShownChanged: {
        if (shown)
            calendar.reset();
    }

    Backdrop {
        id: banner

        width: parent.width
        height: 156
        source: Wallpaper.current ? `file://${Wallpaper.current}` : ""
        middle: 0.15

        Row {
            anchors.left: parent.left
            anchors.leftMargin: Appearance.padding.large + 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: Appearance.spacing.large

            // Kalender meja: tanggalnya kartu yang membalik tiap hari
            FlipText {
                anchors.verticalCenter: parent.verticalCenter
                size: 78
                text: Time.date.getDate()
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    text: Time.date.toLocaleString(Time.locale, "dddd")
                    font.pixelSize: Appearance.font.size.extraLarge
                    font.weight: Font.Medium
                }

                StyledText {
                    text: Time.date.toLocaleString(Time.locale, "MMMM yyyy")
                    font.pixelSize: Appearance.font.size.large
                }
            }
        }

        Column {
            anchors.right: parent.right
            anchors.rightMargin: Appearance.padding.large + 4
            anchors.verticalCenter: parent.verticalCenter
            visible: Weather.available
            spacing: Appearance.spacing.small

            Row {
                anchors.right: parent.right
                spacing: Appearance.spacing.normal

                MaterialIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: WeatherIcons.get(Weather.kind)
                    font.pixelSize: 34
                }

                BigNumber {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 56
                    text: `${Weather.temp}°`
                }
            }

            StyledText {
                anchors.right: parent.right
                width: Math.min(implicitWidth, 240)
                text: Weather.description
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            StyledText {
                anchors.right: parent.right
                width: Math.min(implicitWidth, 240)
                text: Weather.location
                font.pixelSize: Appearance.font.size.small
                elide: Text.ElideRight
            }
        }
    }

    Calendar {
        id: calendar

        anchors.top: banner.bottom
        anchors.topMargin: Appearance.spacing.large
        width: 300
    }

    ColumnLayout {
        id: right

        anchors.right: parent.right
        anchors.top: banner.bottom
        anchors.topMargin: Appearance.spacing.large
        width: root.width - calendar.width - Appearance.spacing.huge
        spacing: Appearance.spacing.large

        // Tiga hari berdampingan
        RowLayout {
            Layout.fillWidth: true
            visible: Weather.available
            spacing: Appearance.spacing.small

            Repeater {
                model: Weather.forecast

                StyledRect {
                    id: day

                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 104
                    radius: Appearance.radius.normal
                    color: Appearance.colors.surfaceContainer

                    Column {
                        anchors.centerIn: parent
                        spacing: Appearance.spacing.small

                        Caption {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.dayName(day.modelData.date, day.index)
                        }

                        MaterialIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: WeatherIcons.get(day.modelData.kind)
                            font.pixelSize: 24
                        }

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: Appearance.spacing.small

                            StyledText {
                                text: `${day.modelData.max}°`
                                font.weight: Font.Medium
                            }

                            StyledText {
                                text: `${day.modelData.min}°`
                                color: Appearance.colors.textDim
                            }
                        }
                    }
                }
            }
        }

        Caption {
            Layout.fillWidth: true
            text: Weather.available ? I18n.tr("Terasa %1°, kelembapan %2%, angin %3 km/jam", Weather.feelsLike, Weather.humidity, Weather.wind) : I18n.tr("Cuaca belum tersedia")
            wrapMode: Text.Wrap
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
