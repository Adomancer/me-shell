import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

// Baterai (persen, sisa waktu) dan pilihan power profile.
ColumnLayout {
    id: root

    readonly property int pageWidth: 340

    spacing: Appearance.spacing.normal

    // Kartunya sendiri terisi sebanyak baterainya
    Card {
        Layout.fillWidth: true
        visible: Battery.available
        level: Battery.percentage
        levelColor: Battery.low ? Appearance.colors.error : Appearance.colors.primary

        BigNumber {
            Layout.bottomMargin: Appearance.spacing.small
            text: `${Math.round(Battery.percentage * 100)}%`
            size: 56
            color: Battery.low ? Appearance.colors.error : Appearance.colors.text
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            StyledText {
                text: Battery.charging ? I18n.tr("Mengisi daya") : Battery.plugged ? I18n.tr("Listrik tersambung") : I18n.tr("Memakai baterai")
                font.weight: Font.Medium
            }

            StyledText {
                Layout.fillWidth: true
                text: Battery.timeLeftText ? (Battery.charging ? I18n.tr("Penuh dalam %1", Battery.timeLeftText) : I18n.tr("Sisa %1", Battery.timeLeftText)) : Battery.plugged ? I18n.tr("Baterai sedang tidak diisi") : I18n.tr("Sisa waktu belum diketahui")
                color: Appearance.colors.textDim
                font.pixelSize: Appearance.font.size.small
                elide: Text.ElideRight
            }
        }
    }

    ProfilePicker {
        Layout.fillWidth: true
    }
}
