import QtQuick
import qs.components
import qs.services
import qs.utils

// Bulan ini, atau minggu ini saja. Senin duluan; hari ini berlatar aksen.
LockElement {
    id: root

    readonly property int cellSize: 34
    // Senin di baris pertama; dihitung ulang sekali sehari
    readonly property date first: {
        Time.today;
        const now = new Date();
        const base = variant === "week" ? now : new Date(now.getFullYear(), now.getMonth(), 1);
        return new Date(base.getFullYear(), base.getMonth(), base.getDate() - (base.getDay() + 6) % 7);
    }
    readonly property int days: {
        if (variant === "week")
            return 7;
        const now = new Date(first.getFullYear(), first.getMonth(), first.getDate() + 10);
        const last = new Date(now.getFullYear(), now.getMonth() + 1, 0);
        return Math.ceil((Math.round((last - first) / 86400000) + 1) / 7) * 7;
    }

    implicitWidth: grid.implicitWidth
    implicitHeight: grid.implicitHeight

    Grid {
        id: grid

        columns: 7
        columnSpacing: 4

        Repeater {
            model: 7

            Caption {
                required property int index

                width: root.cellSize
                height: 24
                horizontalAlignment: Text.AlignHCenter
                text: Time.locale.dayName((index + 1) % 7, Locale.NarrowFormat)
            }
        }

        Repeater {
            model: root.days

            StyledRect {
                id: day

                required property int index
                readonly property date value: new Date(root.first.getFullYear(), root.first.getMonth(), root.first.getDate() + index)
                readonly property bool isToday: value.toDateString() === Time.today
                readonly property bool inMonth: root.variant === "week" || value.getMonth() === new Date().getMonth()

                width: root.cellSize
                height: root.cellSize
                radius: height / 2
                color: isToday ? Appearance.colors.primary : "transparent"

                StyledText {
                    anchors.centerIn: parent
                    text: day.value.getDate()
                    color: day.isToday ? Appearance.colors.primaryText : Appearance.colors.text
                    opacity: day.inMonth ? 1 : 0.35
                    font.weight: day.isToday ? Font.Bold : Font.Normal
                }
            }
        }
    }
}
