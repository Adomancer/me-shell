pragma Singleton

import Quickshell
import QtQuick
import qs.utils

Singleton {
    id: root

    // Nama hari dan bulan ikut bahasa shell, apa pun locale sistemnya
    readonly property var locale: Qt.locale(I18n.language)
    readonly property date date: clock.date
    readonly property string time: Qt.formatDateTime(clock.date, Config.clockFormat)
    // Hanya berubah sekali sehari; untuk kalender yang tidak perlu dihitung ulang tiap menit
    readonly property string today: clock.date.toDateString()
    readonly property int hour: clock.date.getHours()
    readonly property string greeting: hour < 11 ? I18n.tr("Selamat pagi") : hour < 15 ? I18n.tr("Selamat siang") : hour < 19 ? I18n.tr("Selamat sore") : I18n.tr("Selamat malam")

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
