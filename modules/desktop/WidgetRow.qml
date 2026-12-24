import QtQuick
import QtQuick.Layouts
import qs.components
import qs.modules.settings
import qs.utils
import "../../utils/DesktopLayout.js" as DesktopLayout

// Satu widget di daftar editor: namanya, dan pengaturannya kalau sedang dipilih.
StyledRect {
    id: root

    // null sesaat setelah widgetnya dihapus
    property var item: null
    property bool open: false
    readonly property var type: DesktopLayout.type(item?.id ?? "") ?? ({
            label: "",
            icon: "",
            variants: []
        })
    readonly property bool hasText: item?.id === "note" || item?.id === "photo"

    signal toggled
    // tag = nama slider, supaya geseran beruntun jadi satu langkah undo
    signal changed(var changes, string tag)
    signal duplicated
    signal removed
    // Selesai mengetik
    signal typed

    implicitHeight: open ? 40 + options.implicitHeight + Appearance.padding.normal : 40
    radius: Appearance.radius.normal
    color: open ? Appearance.colors.surfaceContainerLow : "transparent"
    clip: true

    component Range: RowLayout {
        id: range

        property string label
        property real from
        property real to
        property real value

        signal moved(real value)

        spacing: Appearance.spacing.normal

        StyledText {
            Layout.preferredWidth: 76
            text: range.label
            color: Appearance.colors.textDim
        }

        StyledSlider {
            Layout.fillWidth: true
            value: (range.value - range.from) / (range.to - range.from)
            step: 0.05 / (range.to - range.from)
            onMoved: v => range.moved(range.from + v * (range.to - range.from))
        }

        StyledText {
            Layout.preferredWidth: 42
            horizontalAlignment: Text.AlignRight
            text: `${Math.round(range.value * 100)}%`
            color: Appearance.colors.textDim
        }
    }

    Item {
        width: parent.width
        height: 40

        MaterialIcon {
            id: icon

            anchors.left: parent.left
            anchors.leftMargin: Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            text: root.type.icon
        }

        StyledText {
            id: name

            anchors.left: icon.right
            anchors.leftMargin: Appearance.spacing.normal
            anchors.verticalCenter: parent.verticalCenter
            text: I18n.tr(root.type.label)
        }

        // Membedakan beberapa catatan atau gambar
        Caption {
            anchors.left: name.right
            anchors.leftMargin: Appearance.spacing.normal
            anchors.right: parent.right
            anchors.rightMargin: Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            visible: root.hasText && !root.open
            text: root.item?.id === "photo" ? (root.item?.text ?? "").split("/").pop() : root.item?.text ?? ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
        }

        StateLayer {
            radius: root.radius
            onClicked: root.toggled()
        }
    }

    ColumnLayout {
        id: options

        x: Appearance.padding.normal
        y: 40
        width: parent.width - x * 2
        visible: root.open
        spacing: Appearance.spacing.small

        Loader {
            Layout.fillWidth: true
            active: root.open && root.hasText
            visible: active
            Keys.onEscapePressed: root.typed()

            sourceComponent: SettingText {
                color: Appearance.colors.surfaceContainerHigh
                value: root.item?.text ?? ""
                placeholder: root.item?.id === "photo" ? I18n.tr("Path gambar, misalnya ~/Pictures/foto.jpg") : I18n.tr("Tulis catatan")
                onCommitted: v => {
                    if (root.item && v !== root.item.text)
                        root.changed({
                            text: v
                        }, "");
                }
            }
        }

        SettingCycle {
            Layout.fillWidth: true
            visible: root.type.variants.length > 1
            color: Appearance.colors.surfaceContainerHigh
            labelWidth: options.width - 76
            options: root.type.variants.map(o => o[0])
            value: root.item?.variant ?? ""
            format: v => I18n.tr(root.type.variants.find(o => o[0] === v)?.[1] ?? "")
            onPicked: v => root.changed({
                variant: v
            }, "")
        }

        Range {
            Layout.fillWidth: true
            label: I18n.tr("Ukuran")
            from: DesktopLayout.MIN_SCALE
            to: DesktopLayout.MAX_SCALE
            value: root.item?.scale ?? 1
            onMoved: v => root.changed({
                scale: v
            }, "scale")
        }

        Range {
            Layout.fillWidth: true
            label: I18n.tr("Kejelasan")
            from: DesktopLayout.MIN_OPACITY
            to: 1
            value: root.item?.opacity ?? 1
            onMoved: v => root.changed({
                opacity: v
            }, "opacity")
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 36

            StyledText {
                Layout.fillWidth: true
                text: I18n.tr("Latar")
                color: Appearance.colors.textDim
            }

            StyledSwitch {
                checked: root.item?.card ?? false
                onToggled: v => root.changed({
                    card: v
                }, "")
            }
        }

        Row {
            spacing: Appearance.spacing.small

            TextButton {
                icon: "content_copy"
                text: I18n.tr("Duplikat")
                onClicked: root.duplicated()
            }

            TextButton {
                icon: "delete"
                text: I18n.tr("Hapus")
                onClicked: root.removed()
            }
        }
    }
}
