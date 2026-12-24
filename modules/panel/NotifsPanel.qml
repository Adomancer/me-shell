import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.utils
import qs.modules.notifs

// Riwayat notifikasi, dikelompokkan per aplikasi.
Item {
    id: root

    property bool shown: false

    implicitWidth: 400
    // Setinggi isinya; drawer membatasi ke tinggi layar, sisanya digulir
    implicitHeight: header.implicitHeight + Appearance.spacing.large + (list.count > 0 ? list.contentHeight : 48)

    RowLayout {
        id: header

        width: parent.width
        spacing: Appearance.spacing.small

        Heading {
            Layout.fillWidth: true
            text: I18n.tr("Notifikasi")
        }

        TextButton {
            visible: Notifs.list.length > 0
            type: "text"
            text: I18n.tr("Bersihkan")
            onClicked: Notifs.clearAll()
        }

        IconButton {
            icon: Notifs.dnd ? "notifications_off" : "notifications"
            type: "tonal"
            toggled: Notifs.dnd
            onClicked: Notifs.toggleDnd()
        }
    }

    ListView {
        id: list

        anchors.top: header.bottom
        anchors.topMargin: Appearance.spacing.large
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        spacing: Appearance.spacing.large
        boundsBehavior: Flickable.StopAtBounds

        // Satu baris per aplikasi, urut dari notifikasi terbaru. Nilainya string, jadi delegate tetap
        // sama saat notifikasi dalam grup bertambah/berkurang.
        model: ScriptModel {
            values: Object.keys(Notifs.groups)
        }

        delegate: Column {
            id: group

            required property string modelData
            readonly property var items: Notifs.groups[modelData] ?? []
            property bool expanded: false

            width: ListView.view.width
            spacing: Appearance.spacing.small

            RowLayout {
                width: parent.width
                spacing: Appearance.spacing.small

                AppIcon {
                    readonly property string appIcon: group.items[0]?.appIcon ?? ""

                    visible: appIcon !== ""
                    size: 18
                    source: appIcon ? Quickshell.iconPath(appIcon, true) : ""
                }

                StyledText {
                    Layout.fillWidth: true
                    text: group.modelData
                    color: Appearance.colors.textDim
                    elide: Text.ElideRight
                }

                IconButton {
                    visible: group.items.length > 1
                    icon: group.expanded ? "expand_less" : "expand_more"
                    onClicked: group.expanded = !group.expanded
                }

                IconButton {
                    icon: "close"
                    onClicked: {
                        for (const n of group.items)
                            n.dismiss();
                    }
                }
            }

            // Tertutup: hanya yang terbaru; terbuka: semua
            Repeater {
                model: ScriptModel {
                    values: group.expanded ? group.items : group.items.slice(0, 1)
                }

                NotifCard {
                    required property var modelData

                    width: group.width
                    notif: modelData
                    showApp: false
                }
            }

            TextButton {
                x: -Appearance.padding.normal
                visible: !group.expanded && group.items.length > 1
                type: "text"
                text: I18n.tr("%1 lagi", group.items.length - 1)
                onClicked: group.expanded = true
            }
        }

        add: Transition {
            Anim {
                property: "opacity"
                from: 0
                to: 1
            }
        }

        remove: Transition {
            Anim {
                property: "x"
                to: list.width
                easing.bezierCurve: Appearance.anim.curves.emphasizedAccel
            }
            Anim {
                property: "opacity"
                to: 0
            }
        }

        displaced: Transition {
            Anim {
                property: "y"
                duration: Appearance.anim.durations.normal
                easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
            }
            // Item yang tergeser di tengah animasi masuk langsung dirapikan
            Anim {
                property: "opacity"
                to: 1
            }
        }
    }

    Caption {
        anchors.top: header.bottom
        anchors.topMargin: Appearance.spacing.large
        visible: list.count === 0
        text: Notifs.dnd ? I18n.tr("Senyap: notifikasi baru masuk ke sini tanpa popup") : I18n.tr("Belum ada notifikasi")
    }
}
