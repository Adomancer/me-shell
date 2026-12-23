import QtQuick
import qs.components
import qs.services
import qs.utils

// "greeting" = Selamat pagi, Nama. "photo" = foto dari ~/.face (atau inisial) di atas nama.
LockElement {
    id: root

    readonly property string firstName: UserInfo.displayName.split(" ")[0]

    implicitWidth: col.implicitWidth
    implicitHeight: col.implicitHeight

    Column {
        id: col

        spacing: Appearance.spacing.large

        StyledClippingRect {
            x: root.alignX(width)
            visible: root.variant === "photo"
            width: 96
            height: 96
            radius: 48
            color: Appearance.colors.surfaceContainerHigh

            StyledText {
                anchors.centerIn: parent
                visible: photo.status !== Image.Ready
                text: UserInfo.displayName.charAt(0).toUpperCase()
                font.pixelSize: 40
            }

            Image {
                id: photo

                anchors.fill: parent
                source: root.variant === "photo" ? `file://${UserInfo.avatar}` : ""
                sourceSize: Qt.size(192, 192)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        StyledText {
            x: root.alignX(width)
            text: root.variant === "photo" ? UserInfo.displayName : `${Time.greeting}, ${root.firstName}`
            font.pixelSize: Appearance.font.size.large
            font.weight: Font.Medium
        }
    }
}
