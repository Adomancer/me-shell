import QtQuick
import qs.components
import qs.services
import qs.utils

// "large" = angka tanggal besar dengan hari dan bulan di sebelahnya.
LockElement {
    id: root

    readonly property bool large: variant === "large"

    implicitWidth: large ? big.implicitWidth : label.implicitWidth
    implicitHeight: large ? big.implicitHeight : label.implicitHeight

    StyledText {
        id: label

        visible: !root.large
        text: Time.date.toLocaleString(Time.locale, root.variant === "short" ? "ddd, d MMM" : "dddd, d MMMM")
        font.pixelSize: Appearance.font.size.large
    }

    Row {
        id: big

        visible: root.large
        spacing: Appearance.spacing.large

        BigNumber {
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
                text: Time.date.toLocaleString(Time.locale, "MMMM")
                font.pixelSize: Appearance.font.size.large
                color: Appearance.colors.textDim
            }
        }
    }
}
