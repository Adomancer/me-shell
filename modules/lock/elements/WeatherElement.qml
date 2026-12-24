import QtQuick
import qs.components
import qs.services
import qs.utils
import "../../../utils/WeatherIcons.js" as WeatherIcons

LockElement {
    id: root

    function dayName(date: string, index: int): string {
        if (index === 0)
            return I18n.tr("Hari ini");
        const [y, m, d] = date.split("-").map(Number);
        return new Date(y, m - 1, d).toLocaleDateString(Time.locale, "dddd");
    }

    visible: Weather.available || editing
    implicitWidth: col.implicitWidth
    implicitHeight: col.implicitHeight

    Column {
        id: col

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
