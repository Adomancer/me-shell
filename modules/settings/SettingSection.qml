import QtQuick
import QtQuick.Layouts
import qs.components
import qs.utils

// Judul grup setting
Heading {
    property string title: ""

    Layout.fillWidth: true
    Layout.topMargin: Appearance.spacing.huge
    Layout.bottomMargin: Appearance.spacing.small
    text: title
}
