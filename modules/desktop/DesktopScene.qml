import Quickshell
import QtQuick
import QtQuick.Effects
import qs.components
import qs.modules.desktop.elements
import qs.modules.lock.elements
import qs.utils
import "../../utils/DesktopLayout.js" as DesktopLayout
import "../../utils/LockLayout.js" as LockLayout

// Semua widget desktop dari satu daftar. Dipakai desktop asli dan editornya, jadi yang terlihat di editor persis yang
// muncul di desktop. Elemennya sama dengan lockscreen, ditambah lirik dan gambar.
Item {
    id: root

    // Hasil DesktopLayout.normalize()
    property var layout: []
    property bool editing: false
    // Tertutup window: yang bergerak berhenti, sisanya tetap di tempatnya
    property bool paused: false
    // Sembunyikan jam selama ada panel terbuka, supaya tidak ada dua jam sekaligus
    property bool hideClock: false
    // Dibuat di atas setiap widget, dengan property `slot`; dipakai editor untuk memilih dan menyeret
    property Component handle: null
    property int selected: 0
    // Untuk mask input: slot-slotnya ada di body.children
    readonly property Item body: body

    // Klik kanan pada widget
    signal menu(uid: int)

    readonly property var parts: ({
            clock: clockPart,
            date: datePart,
            lyrics: lyricsPart,
            music: musicPart,
            visual: visualPart,
            weather: weatherPart,
            calendar: calendarPart,
            tasks: tasksPart,
            focus: focusPart,
            system: systemPart,
            battery: batteryPart,
            profile: profilePart,
            photo: photoPart,
            note: notePart
        })

    function slotOf(uid: int): Item {
        for (let i = 0; i < slots.count; i++) {
            const s = slots.itemAt(i);
            if (s?.modelData === uid)
                return s;
        }
        return null;
    }

    Component {
        id: clockPart

        ClockElement {}
    }
    Component {
        id: datePart

        DateElement {}
    }
    Component {
        id: lyricsPart

        LyricsElement {}
    }
    Component {
        id: musicPart

        MusicElement {}
    }
    Component {
        id: visualPart

        VisualElement {}
    }
    Component {
        id: weatherPart

        WeatherElement {}
    }
    Component {
        id: calendarPart

        CalendarElement {}
    }
    Component {
        id: tasksPart

        TasksElement {}
    }
    Component {
        id: focusPart

        FocusElement {}
    }
    Component {
        id: systemPart

        SystemElement {}
    }
    Component {
        id: batteryPart

        BatteryElement {}
    }
    Component {
        id: profilePart

        ProfileElement {}
    }
    Component {
        id: photoPart

        PhotoElement {}
    }
    Component {
        id: notePart

        NoteElement {}
    }

    Item {
        id: body

        anchors.fill: parent

        Repeater {
            id: slots

            // ScriptModel hanya menambah/membuang yang berubah; widget lain tidak dibuat ulang saat digeser
            model: ScriptModel {
                values: root.layout.map(i => i.uid)
            }

            Item {
                id: slot

                required property int modelData
                readonly property var found: DesktopLayout.get(root.layout, modelData)
                // Item terakhir tetap dipakai selama delegate sedang dibuang
                property var item: DesktopLayout.get(root.layout, modelData)
                // Elemen dirancang untuk layar setinggi 1080
                readonly property real factor: (resizing ? liveScale : item.scale) * root.height / 1080
                readonly property real pad: item.card ? Appearance.padding.large * factor : 0
                readonly property bool wide: item.id === "visual" && item.variant === "wide"
                readonly property bool shown: part.item?.visible ?? false
                // Visualizer hanya hiasan; klik di atasnya diteruskan
                readonly property bool solid: shown && item.id !== "visual"
                readonly property point pos: {
                    const p = LockLayout.place(item, width, height, root.width, root.height);
                    return Qt.point(Math.round(p.x), Math.round(p.y));
                }

                // Diisi editor selama widget diseret atau pojoknya ditarik
                property bool dragging: false
                property real dragX: 0
                property real dragY: 0
                property bool resizing: false
                property real liveScale: 1

                onFoundChanged: {
                    if (found)
                        item = found;
                }
                // Visualizer selebar layar tidak boleh menutupi pegangan widget lain
                z: root.editing && root.selected === modelData ? 2 : item.id === "visual" ? 0 : 1
                x: dragging ? dragX : pos.x
                y: dragging ? dragY : pos.y
                width: (part.item?.implicitWidth ?? 0) * factor + pad * 2
                height: (part.item?.implicitHeight ?? 0) * factor + pad * 2

                Behavior on x {
                    enabled: root.editing && !slot.dragging && !slot.resizing

                    Anim {
                        duration: Appearance.anim.durations.normal
                        easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                    }
                }
                Behavior on y {
                    enabled: root.editing && !slot.dragging && !slot.resizing

                    Anim {
                        duration: Appearance.anim.durations.normal
                        easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.editing && slot.solid
                    acceptedButtons: Qt.RightButton
                    onClicked: root.menu(slot.modelData)
                }

                Item {
                    anchors.fill: parent
                    opacity: root.hideClock && slot.item.id === "clock" ? 0 : slot.item.opacity

                    Behavior on opacity {
                        Anim {
                            duration: Appearance.anim.durations.normal
                        }
                    }

                    // Bayangan lembut supaya tetap terbaca di wallpaper terang. Layer dipasang di luar skala, jadi
                    // widget yang dibesarkan tetap tajam.
                    layer.enabled: !slot.item.card && slot.item.id !== "visual"
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowBlur: 0.8
                        shadowColor: Appearance.alpha(Appearance.colors.background, 0.7)
                        shadowVerticalOffset: 2
                    }

                    StyledRect {
                        anchors.fill: parent
                        visible: slot.item.card && slot.shown
                        radius: Appearance.radius.large * slot.factor
                        color: Appearance.alpha(Appearance.colors.surfaceContainer, 0.82)
                    }

                    Loader {
                        id: part

                        x: slot.pad
                        y: slot.pad
                        width: item?.implicitWidth ?? 0
                        height: item?.implicitHeight ?? 0
                        transformOrigin: Item.TopLeft
                        scale: slot.factor
                        sourceComponent: root.parts[slot.item.id] ?? null
                        onLoaded: {
                            const el = item as LockElement;
                            el.editing = Qt.binding(() => root.editing);
                            el.paused = Qt.binding(() => root.paused);
                            el.interactive = Qt.binding(() => !root.editing);
                            el.stageWidth = Qt.binding(() => root.width / slot.factor);
                            el.variant = Qt.binding(() => slot.item.variant);
                            el.text = Qt.binding(() => slot.item.text);
                            el.align = Qt.binding(() => slot.item.h);
                        }
                    }
                }

                Loader {
                    // Lebih besar dari widgetnya supaya yang kecil pun mudah dipegang
                    anchors.fill: parent
                    anchors.margins: slot.wide ? 0 : -12
                    active: root.handle !== null
                    sourceComponent: root.handle
                    onLoaded: item.slot = slot
                }
            }
        }
    }
}
