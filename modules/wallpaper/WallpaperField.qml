import Quickshell
import QtQuick
import Qt.labs.folderlistmodel
import qs.components
import qs.services
import qs.utils
import "../../utils/WallField.js" as WallField

// Koleksi wallpaper sebagai spektrum: satu titik per gambar, berwarna seperti gambarnya, diurutkan menurut hue. Seluruh
// layar menjadi wallpaper dari titik yang ditunjuk. Panah atau mouse untuk menjelajah, Enter atau klik untuk memakai,
// ketik untuk menyaring menurut nama file.
Item {
    id: root

    readonly property var paths: {
        const out = [];
        for (let i = 0; i < walls.count; i++)
            out.push(walls.get(i, "filePath"));
        return out;
    }
    readonly property var field: WallField.arrange(paths.filter(p => WallColors.known[p]).map(p => Object.assign({
            id: p
        }, WallColors.known[p])))
    property string query: ""
    readonly property var matches: query === "" ? paths : paths.filter(p => name(p).toLowerCase().includes(query.toLowerCase()))
    readonly property var matched: new Set(matches)
    property string selected: Wallpaper.current
    readonly property var spot: field.spots[selected] ?? null

    readonly property int cell: Math.max(8, Math.floor(Math.min(30, (width - 160) / Math.max(1, field.cols), height * 0.42 / Math.max(1, field.rows))))
    // Pusat pembesaran, meluncur mengikuti pilihan
    property real focusCol: spot?.col ?? 0
    property real focusRow: spot?.row ?? 0
    // 0..1, titik-titik naik bergantian dari kiri saat dibuka dan turun lagi saat ditutup
    property real shown: 0
    property bool leaving: false

    signal done

    function name(path: string): string {
        return path.split("/").pop();
    }

    function ink(path: string): color {
        const c = WallColors.known[path];
        if (!c)
            return "white";
        // Yang sangat gelap digeser supaya tetap terlihat; abu-abu memakai rentang penuh karena hanya itu pembedanya
        return c.neutral ? Qt.hsla(0, 0, 0.3 + 0.65 * Math.sqrt(c.l), 1) : Qt.hsla(c.h, Math.min(0.85, c.s), Math.max(0.42, Math.min(0.82, c.l)), 1);
    }

    function move(dx: int, dy: int): void {
        selected = WallField.step(field, matches, selected, dx, dy) || selected;
    }

    function pointTo(x: real, y: real): void {
        const hit = WallField.nearest(field, matches, x / cell - 0.5, (dots.height - y) / cell - 0.5, 1.2);
        if (hit)
            selected = hit;
    }

    function use(): void {
        if (leaving)
            return;
        if (selected && selected !== Wallpaper.current)
            Wallpaper.set(selected);
        leave();
    }

    function leave(): void {
        leaving = true;
        exit.start();
    }

    onPathsChanged: WallColors.request(paths)
    onMatchesChanged: {
        if (query !== "" && matches.length > 0 && !matches.includes(selected))
            selected = matches.find(p => field.spots[p]) ?? selected;
    }
    // Panah yang ditahan melewati banyak titik; hanya yang disinggahi yang dimuat
    onSelectedChanged: settle.restart()
    Component.onCompleted: {
        picture.source = selected ? `file://${selected}` : "";
        forceActiveFocus();
        enter.start();
    }

    focus: true
    Keys.onPressed: event => {
        const way = ({
                [Qt.Key_Left]: [-1, 0],
                [Qt.Key_Right]: [1, 0],
                [Qt.Key_Up]: [0, 1],
                [Qt.Key_Down]: [0, -1]
            })[event.key];
        if (way)
            move(way[0], way[1]);
        else if (event.key === Qt.Key_Escape)
            query !== "" ? query = "" : leave();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            use();
        else if (event.key === Qt.Key_Backspace)
            query = query.slice(0, -1);
        else if (event.key === Qt.Key_Tab && matches.length > 0)
            selected = matches[Math.floor(Math.random() * matches.length)];
        else if (event.text.length === 1 && event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.MetaModifier | Qt.AltModifier)))
            query = (query + event.text).replace(/^ +/, "");
        else
            return;
        event.accepted = true;
    }

    Behavior on focusCol {
        Anim {
            easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
        }
    }
    Behavior on focusRow {
        Anim {
            easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
        }
    }

    Timer {
        id: settle

        interval: 70
        onTriggered: {
            if (root.spot)
                picture.origin = dots.mapToItem(root, (root.spot.col + 0.5) * root.cell, dots.height - (root.spot.row + 0.5) * root.cell);
            picture.source = `file://${root.selected}`;
        }
    }

    SequentialAnimation {
        id: enter

        Anim {
            target: root
            property: "shown"
            to: 1
            duration: Appearance.anim.durations.extraLarge * 1.3
            easing.type: Easing.Linear
        }
    }

    SequentialAnimation {
        id: exit

        Anim {
            target: root
            property: "shown"
            to: 0
            duration: Appearance.anim.durations.normal
            easing.type: Easing.Linear
        }
        Anim {
            target: root
            property: "opacity"
            to: 0
            duration: Appearance.anim.durations.normal
        }
        ScriptAction {
            script: root.done()
        }
    }

    FolderListModel {
        id: walls

        folder: `file://${Config.wallpaperDir}`
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
        showDirs: false
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.background
        opacity: Math.min(1, root.shown * 4)
    }

    HalftoneImage {
        id: picture

        anchors.fill: parent
        opacity: root.leaving ? 1 : Math.min(1, root.shown * 4)
    }

    // Klik di luar titik = batal
    MouseArea {
        anchors.fill: parent
        onClicked: root.leave()
    }

    // Digelapkan hanya di belakang titik-titiknya. Selalu gelap, juga di tema terang: yang di atasnya warna gambar.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: dots.height + 260
        opacity: root.shown
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "transparent"
            }
            GradientStop {
                position: 0.45
                color: Qt.rgba(0, 0, 0, 0.66)
            }
            GradientStop {
                position: 1
                color: Qt.rgba(0, 0, 0, 0.86)
            }
        }
    }

    Item {
        id: dots

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 92
        width: root.field.cols * root.cell
        height: root.field.rows * root.cell

        MouseArea {
            anchors.fill: parent
            anchors.margins: -root.cell
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            // Kursor yang kebetulan sudah di sini saat dibuka tidak ikut memilih
            property bool moved: false
            property point last: Qt.point(-1, -1)

            onPositionChanged: mouse => {
                if (last.x >= 0 && (mouse.x !== last.x || mouse.y !== last.y))
                    root.pointTo(mouse.x - root.cell, mouse.y - root.cell);
                last = Qt.point(mouse.x, mouse.y);
            }
            onClicked: mouse => {
                root.pointTo(mouse.x - root.cell, mouse.y - root.cell);
                root.use();
            }
        }

        Repeater {
            model: ScriptModel {
                values: root.paths
            }

            Rectangle {
                id: dot

                required property string modelData
                readonly property var place: root.field.spots[modelData] ?? null
                readonly property bool current: modelData === root.selected
                readonly property bool match: root.matched.has(modelData)
                property real col: place?.col ?? 0
                property real row: place?.row ?? 0
                // Jarak ke pilihan: tetangganya ikut membesar dan menyingkir sedikit
                readonly property real dx: col - root.focusCol
                readonly property real dy: root.focusRow - row
                readonly property real far: Math.hypot(dx, dy)
                readonly property real pull: Math.exp(-far * far / 5)
                readonly property real push: far > 0.01 ? pull * root.cell * 0.55 * Math.min(1, far) / far : 0
                readonly property real rise: Math.max(0, Math.min(1, root.shown * 2 - col / Math.max(1, root.field.cols)))

                x: (col + 0.5) * root.cell - width / 2 + dx * push
                y: dots.height - (row + 0.5) * root.cell - height / 2 + dy * push + (1 - rise) * (1 - rise) * 60
                z: current ? 2 : pull
                width: root.cell * 0.68
                height: width
                radius: width / 2
                visible: place !== null
                opacity: rise * (match ? 1 : 0.18)
                scale: match ? current ? 1.9 : 1 + pull * 0.25 : 0.6
                color: root.ink(modelData)
                border.width: current ? 1.5 : 0
                border.color: "white"

                Behavior on scale {
                    Anim {
                        easing.bezierCurve: Appearance.anim.curves.emphasizedDecel
                    }
                }
                // Selama warnanya masih dihitung, susunannya bergeser
                Behavior on col {
                    enabled: dot.visible

                    Anim {}
                }
                Behavior on row {
                    enabled: dot.visible

                    Anim {}
                }

                // Wallpaper yang sedang dipakai
                Rectangle {
                    anchors.centerIn: parent
                    visible: dot.modelData === Wallpaper.current
                    width: Math.max(4, parent.width * 0.32)
                    height: width
                    radius: width / 2
                    color: "white"
                }
            }
        }
    }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 36
        width: Math.min(parent.width - 80, Math.max(720, dots.width))
        height: 24
        opacity: root.shown

        StyledText {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width / 2
            text: root.paths.length === 0 ? I18n.tr("Tidak ada gambar di folder ini") : root.query === "" ? root.name(root.selected) : root.matches.length === 0 ? I18n.tr("Tidak ada yang bernama \"%1\"", root.query) : I18n.tr("\"%1\" cocok dengan %2 gambar", root.query, root.matches.length)
            textFormat: Text.PlainText
            color: "white"
            font.pixelSize: Appearance.font.size.larger
            elide: Text.ElideMiddle
        }

        StyledText {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: I18n.tr("Enter untuk memakai, Tab untuk acak, ketik untuk mencari")
            color: Qt.rgba(1, 1, 1, 0.65)
        }
    }
}
