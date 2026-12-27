import QtQuick
import qs.components
import qs.services
import qs.utils
import "../../../utils/WeatherIcons.js" as WeatherIcons

// "large" = suhu besar, keadaannya, dan suhu tertinggi dan terendah hari ini.
LockElement {
    id: root

    readonly property bool large: variant === "large"
    readonly property var today: Weather.forecast[0] ?? null

    function dayName(date: string, index: int): string {
        if (index === 0)
            return I18n.tr("Hari ini");
        const [y, m, d] = date.split("-").map(Number);
        return new Date(y, m - 1, d).toLocaleDateString(Time.locale, "dddd");
    }

    visible: Weather.available || editing
    implicitWidth: large ? big.implicitWidth : col.implicitWidth
    implicitHeight: large ? big.implicitHeight : col.implicitHeight

    Row {
        id: big

        visible: root.large
        spacing: Appearance.spacing.large

        BigNumber {
            text: Weather.available ? `${Weather.temp}°` : "--"
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            MaterialIcon {
                text: WeatherIcons.get(Weather.kind)
                font.pixelSize: Appearance.font.size.extraLarge
                color: Appearance.colors.primary
            }

            StyledText {
                width: Math.min(implicitWidth, 260)
                text: Weather.available ? Weather.description : I18n.tr("Cuaca")
                font.pixelSize: Appearance.font.size.larger
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            StyledText {
                visible: root.today !== null
                text: root.today ? I18n.tr("%1° sampai %2°", root.today.min, root.today.max) : ""
                color: Appearance.colors.textDim
            }
        }
    }

    Column {
        id: col

        visible: !root.large
        spacing: Appearance.spacing.large

        Row {
            x: root.alignX(width)
            spacing: Appearance.spacing.normal

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: WeatherIcons.get(Weather.kind)
                font.pixelSize: 40
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    text: Weather.available ? `${Weather.temp}°` : "--"
                    font.pixelSize: Appearance.font.size.large
                    font.weight: Font.Medium
                }

                StyledText {
                    width: Math.min(implicitWidth, 260)
                    text: Weather.available ? Weather.description : I18n.tr("Cuaca")
                    color: Appearance.colors.textDim
                    elide: Text.ElideRight
                }
            }
        }

        Column {
            visible: root.variant === "days" && Weather.available
            spacing: Appearance.spacing.small

            Repeater {
                model: Weather.forecast

                Row {
                    id: day

                    required property var modelData
                    required property int index

                    spacing: Appearance.spacing.normal

                    StyledText {
                        width: 90
                        text: root.dayName(day.modelData.date, day.index)
                    }

                    MaterialIcon {
                        width: 28
                        text: WeatherIcons.get(day.modelData.kind)
                        font.pixelSize: Appearance.font.size.large
                        color: Appearance.colors.textDim
                    }

                    StyledText {
                        width: 32
                        horizontalAlignment: Text.AlignRight
                        text: `${day.modelData.max}°`
                    }

                    StyledText {
                        width: 32
                        horizontalAlignment: Text.AlignRight
                        text: `${day.modelData.min}°`
                        color: Appearance.colors.textDim
                    }
                }
            }
        }
    }
}
