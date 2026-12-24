import QtQuick
import qs.components
import qs.services
import qs.utils

// Notifikasi yang menunggu. Bawaannya hanya jumlah; "apps" menambah nama aplikasinya, dan "content"
// menampilkan pengirim serta isinya ke siapa pun yang melihat layar.
LockElement {
    id: root

    readonly property int count: Notifs.list.length
    readonly property bool sample: editing && count === 0
    readonly property var apps: sample ? [["Discord", 2], ["Email", 1]] : Object.keys(Notifs.groups).slice(0, 5).map(k => [k, Notifs.groups[k].length])
    readonly property var latest: sample ? [
        {
            appName: "Discord",
            summary: I18n.tr("Nama pengirim"),
            body: I18n.tr("Isi pesannya tampil di sini")
        }
    ] : [...Notifs.list].reverse().slice(0, 4)

    visible: count > 0 || editing
    implicitWidth: page.item?.implicitWidth ?? 0
    implicitHeight: variant === "count" ? lineHeight : page.item?.implicitHeight ?? 0

    Loader {
        id: page

        sourceComponent: root.variant === "apps" ? apps : root.variant === "content" ? content : number
    }

    Component {
        id: number

        StyledText {
            height: root.lineHeight
            verticalAlignment: Text.AlignVCenter
            text: I18n.tr("%1 notifikasi", root.sample ? 3 : root.count)
        }
    }

    Component {
        id: apps

        Column {
            spacing: Appearance.spacing.small

            Repeater {
                model: root.apps

                Row {
                    required property var modelData

                    x: root.alignX(width)
                    spacing: Appearance.spacing.normal

                    StyledText {
                        width: Math.min(implicitWidth, 260)
                        text: parent.modelData[0]
                        elide: Text.ElideRight
                    }

                    StyledText {
                        text: parent.modelData[1]
                        color: Appearance.colors.textDim
                    }
                }
            }
        }
    }

    Component {
        id: content

        Column {
            spacing: Appearance.spacing.normal

            Repeater {
                model: root.latest

                StyledRect {
                    id: card

                    required property var modelData

                    width: 360
                    height: texts.implicitHeight + Appearance.padding.normal * 2
                    radius: Appearance.radius.large
                    color: Appearance.alpha(Appearance.colors.surfaceContainerHigh, 0.75)

                    Column {
                        id: texts

                        x: Appearance.padding.normal + 4
                        y: Appearance.padding.normal
                        width: parent.width - x * 2
                        spacing: 2

                        Caption {
                            width: parent.width
                            text: card.modelData?.appName ?? ""
                            elide: Text.ElideRight
                        }

                        StyledText {
                            width: parent.width
                            text: card.modelData?.summary ?? ""
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        StyledText {
                            width: parent.width
                            visible: text !== ""
                            text: card.modelData?.body ?? ""
                            textFormat: Text.PlainText
                            color: Appearance.colors.textDim
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
