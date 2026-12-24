import QtQuick
import qs.components
import qs.services
import qs.utils

// Timer fokus atau stopwatch, selama ada yang jalan.
LockElement {
    id: root

    visible: Focus.mode !== "idle" || editing
    implicitWidth: row.implicitWidth
    implicitHeight: lineHeight

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter

        spacing: Appearance.spacing.normal

        MaterialIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: "timer"
            color: Appearance.colors.primary
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: `${Focus.mode === "idle" ? I18n.tr("Fokus") : Focus.label} ${Focus.text}`
        }
    }
}
