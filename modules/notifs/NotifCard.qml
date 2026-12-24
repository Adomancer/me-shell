import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils

// Kartu notifikasi. Geser ke kanan untuk menutup.
Item {
    id: root

    property var notif
    property color background: Appearance.colors.surfaceContainer
    // Nama aplikasi tidak perlu diulang kalau kartunya sudah di bawah judul aplikasi itu
    property bool showApp: true
    readonly property bool titled: showApp || critical
    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
    // Nama ikon yang tidak ada di tema dikosongkan; kalau tidak, tampil sebagai kotak ungu-hitam
    readonly property string image: {
        const src = notif?.image ?? "";
        const name = src.startsWith("image://icon/") ? src.slice(13) : "";
        return name && !name.startsWith("/") ? Quickshell.iconPath(name.split("?")[0], true) : src;
    }
    readonly property string appIcon: notif?.appIcon ? Quickshell.iconPath(notif.appIcon, true) : ""
    readonly property bool hovered: hover.hovered

    implicitHeight: card.implicitHeight

    function dismiss(): void {
        root.notif?.dismiss();
    }

    HoverHandler {
        id: hover
    }

    StyledRect {
        id: card

        width: parent.width
        implicitHeight: layout.implicitHeight + Appearance.padding.normal * 2
        radius: Appearance.radius.normal
        color: root.background
        opacity: 1 - Math.min(1, Math.abs(x) / width) * 0.8

        // Kembali ke tempat kalau geseran kurang jauh
        Behavior on x {
            enabled: !swipe.active

            Anim {
                duration: Appearance.anim.durations.normal
                easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
            }
        }

        DragHandler {
            id: swipe

            xAxis.minimum: 0
            yAxis.enabled: false
            onActiveChanged: {
                if (active)
                    return;
                if (card.x > card.width * 0.35)
                    root.dismiss();
                else
                    card.x = 0;
            }
        }

        RowLayout {
            id: layout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Appearance.padding.normal
            spacing: Appearance.spacing.normal + 2

            // Gambar notifikasi atau ikon aplikasinya; tidak ada tempat kosong kalau keduanya tidak ada
            Item {
                Layout.alignment: Qt.AlignTop
                visible: root.image !== "" || root.appIcon !== ""
                implicitWidth: 40
                implicitHeight: 40

                StyledClippingRect {
                    anchors.fill: parent
                    visible: root.image !== ""
                    radius: Appearance.radius.normal
                    color: Appearance.colors.surfaceContainerHigh

                    Image {
                        anchors.fill: parent
                        source: root.image
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                AppIcon {
                    anchors.centerIn: parent
                    visible: root.image === "" && root.appIcon !== ""
                    size: 32
                    source: root.appIcon
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Appearance.spacing.small

                    Caption {
                        Layout.fillWidth: true
                        visible: root.titled
                        text: root.critical ? I18n.tr("Penting, %1", root.notif?.appName ?? "") : root.notif?.appName ?? ""
                        color: root.critical ? Appearance.colors.error : Appearance.colors.textDim
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: !root.titled
                        text: root.notif?.summary ?? ""
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Caption {
                        visible: !close.visible
                        text: Notifs.ago(root.notif)
                        color: Appearance.colors.outline
                    }

                    // Menggantikan waktu saat kursor di atas kartu
                    IconButton {
                        id: close

                        visible: root.hovered
                        icon: "close"
                        size: Appearance.font.size.larger
                        padding: 0
                        onClicked: root.dismiss()
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: root.titled
                    text: root.notif?.summary ?? ""
                    font.weight: Font.Medium
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.notif?.body ?? ""
                    textFormat: Text.StyledText
                    color: Appearance.colors.textDim
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                }

                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: Appearance.spacing.small
                    visible: (root.notif?.actions ?? []).length > 0
                    spacing: Appearance.spacing.small

                    Repeater {
                        model: root.notif?.actions ?? []

                        TextButton {
                            required property var modelData

                            text: modelData.text
                            onClicked: modelData.invoke()
                        }
                    }
                }
            }
        }
    }
}
