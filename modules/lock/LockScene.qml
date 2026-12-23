import Quickshell
import QtQuick
import QtQuick.Effects
import qs.components
import qs.services
import qs.utils
import qs.modules.lock.elements
import "../../utils/LockLayout.js" as LockLayout

// Gambar lockscreen: wallpaper buram dan elemen-elemen dari tata letak. Dipakai lockscreen asli dan editornya,
// jadi yang terlihat di editor persis yang muncul saat terkunci.
Item {
    id: root

    // Scope Lock, atau tiruannya di editor
    property var lock
    // Hasil LockLayout.normalize()
    property var layout: []
    // 0 = wallpaper biasa, 1 = tampil penuh
    property real shown: 1
    property real blur: Config.lockBlur
    property real dim: Config.lockDim
    property bool editing: false
    // Dibuat di atas setiap elemen, dengan property `slot`; dipakai editor untuk memilih dan menyeret
    property Component handle: null
    // Di antara wallpaper dan elemen, misalnya kisi titik editor
    property alias underlay: underlay.data

    // Di mode terang tulisannya gelap, jadi wallpaper dibuat terang, bukan digelapkan
    readonly property bool light: Appearance.colors.background.hslLightness > 0.5

    readonly property var parts: ({
            clock: clockPart,
            date: datePart,
            password: passwordPart,
            profile: profilePart,
            music: musicPart,
            visual: visualPart,
            notifs: notifsPart,
            weather: weatherPart,
            calendar: calendarPart,
            tasks: tasksPart,
            focus: focusPart,
            system: systemPart,
            battery: batteryPart,
            power: powerPart,
            note: notePart
        })

    function slotOf(id: string): Item {
        for (let i = 0; i < slots.count; i++) {
            const s = slots.itemAt(i);
            if (s?.modelData === id)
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
        id: passwordPart

        PasswordElement {}
    }
    Component {
        id: profilePart

        ProfileElement {}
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
        id: notifsPart

        NotifsElement {}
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
        id: powerPart

        PowerElement {}
    }
    Component {
        id: notePart

        NoteElement {}
    }

    // Wallpaper yang makin buram dan redup seiring lock muncul. Jadi sumber shader CRT kalau aktif.
    Item {
        id: backdrop

        anchors.fill: parent
        clip: true

        Image {
            id: wall

            readonly property string path: Config.lockWallpaper || Wallpaper.current

            anchors.fill: parent
            source: path ? `file://${path}` : ""
            fillMode: Image.PreserveAspectCrop
            // Didekode seukuran layar, bukan resolusi asli file (wallpaper 8K = ratusan MB)
            sourceSize: Qt.size(width, height)
            asynchronous: true
            visible: false
        }

        MultiEffect {
            anchors.fill: wall
            source: wall
            blurEnabled: root.blur > 0
            blur: root.shown * root.blur
            blurMax: 64
            brightness: (root.light ? 0.4 : -0.4) * root.dim * root.shown
            saturation: -0.4 * root.dim * root.shown
            // Lebih besar sedikit supaya tepi buram tidak terlihat
            scale: 1 + 0.06 * root.shown * root.blur
        }

        Rectangle {
            anchors.fill: parent
            opacity: root.shown
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: Appearance.alpha(Appearance.colors.background, Math.min(1, root.dim * (root.light ? 0.8 : 0.4)))
                }
                GradientStop {
                    position: 1
                    color: Appearance.alpha(Appearance.colors.background, Math.min(1, root.dim * (root.light ? 1.4 : 1.2)))
                }
            }
        }
    }

    // Shader CRT opsional (jalankan scripts/build-shaders.sh lalu set "crtShader": true)
    Loader {
        anchors.fill: parent
        active: Config.crtShader && !root.editing

        sourceComponent: ShaderEffect {
            id: crt

            property variant source: ShaderEffectSource {
                sourceItem: backdrop
                hideSource: true
                live: true
            }
            property real time: 0
            property real lineCount: height / 3
            property real strength: 0.25

            fragmentShader: Qt.resolvedUrl("../../assets/shaders/crt.frag.qsb")

            // ~20 fps cukup untuk kedip scanline; animasi biasa memaksa render penuh setiap frame
            Timer {
                interval: 50
                repeat: true
                running: true
                onTriggered: crt.time += 0.05
            }
        }
    }

    Item {
        id: underlay

        anchors.fill: parent
    }

    // Isi: naik sedikit saat muncul, menyatu dengan wallpaper lagi saat password benar
    Item {
        anchors.fill: parent
        opacity: root.shown

        transform: Translate {
            y: (1 - root.shown) * 24
        }

        Repeater {
            id: slots

            // ScriptModel hanya menambah/membuang yang berubah; elemen lain tidak dibuat ulang saat digeser
            model: ScriptModel {
                values: root.layout.map(i => i.id)
            }

            Item {
                id: slot

                required property string modelData
                // Item terakhir tetap dipakai selama delegate sedang dibuang
                property var item: LockLayout.item({
                    id: modelData
                })
                readonly property var found: LockLayout.get(root.layout, modelData)
                // Elemen dirancang untuk layar setinggi 1080
                readonly property real factor: LockLayout.SCALES[item.size] * root.height / 1080
                readonly property point pos: {
                    const p = LockLayout.place(item, width, height, root.width, root.height);
                    return Qt.point(Math.round(p.x), Math.round(p.y));
                }

                // Diisi editor selama elemen diseret
                property bool dragging: false
                property real dragX: 0
                property real dragY: 0

                onFoundChanged: {
                    if (found)
                        item = found;
                }
                Component.onCompleted: {
                    if (found)
                        item = found;
                }

                x: dragging ? dragX : pos.x
                y: dragging ? dragY : pos.y
                width: (part.item?.implicitWidth ?? 0) * factor
                height: (part.item?.implicitHeight ?? 0) * factor

                Behavior on x {
                    enabled: root.editing && !slot.dragging

                    Anim {
                        duration: Appearance.anim.durations.normal
                        easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                    }
                }
                Behavior on y {
                    enabled: root.editing && !slot.dragging

                    Anim {
                        duration: Appearance.anim.durations.normal
                        easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                    }
                }

                Loader {
                    id: part

                    width: item?.implicitWidth ?? 0
                    height: item?.implicitHeight ?? 0
                    transformOrigin: Item.TopLeft
                    scale: slot.factor
                    sourceComponent: root.parts[slot.modelData] ?? null
                    onLoaded: {
                        const el = item as LockElement;
                        el.lock = Qt.binding(() => root.lock);
                        el.editing = Qt.binding(() => root.editing);
                        el.variant = Qt.binding(() => slot.item.variant);
                        el.text = Qt.binding(() => slot.item.text);
                        el.align = Qt.binding(() => slot.item.h);
                    }
                }

                Loader {
                    // Lebih besar dari elemennya supaya yang kecil pun mudah dipegang
                    anchors.fill: parent
                    anchors.margins: -12
                    active: root.handle !== null
                    sourceComponent: root.handle
                    onLoaded: item.slot = slot
                }
            }
        }
    }
}
