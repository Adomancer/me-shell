import QtQuick
import qs.components
import qs.services
import qs.utils

LockElement {
    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    StyledText {
        id: label

        text: Time.date.toLocaleString(Time.locale, variant === "short" ? "ddd, d MMM" : "dddd, d MMMM")
        font.pixelSize: Appearance.font.size.large
    }
}
