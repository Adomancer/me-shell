pragma Singleton

import Quickshell
import QtQuick
import qs.utils
import "../utils/WallField.js" as WallField

// Warna yang mewakili setiap wallpaper, untuk pemilihnya. Dihitung sekali per file selama shell hidup, beberapa
// gambar sekaligus; ratusan gambar selesai dalam hitungan detik.
Singleton {
    id: root

    // path -> { h, s, l, neutral }
    property var known: ({})
    property var fresh: ({})
    property var queue: []

    function request(paths: var): void {
        const waiting = new Set(queue);
        queue = queue.concat(paths.filter(p => !known[p] && !fresh[p] && !waiting.has(p)));
        for (let i = 0; i < workers.count; i++)
            workers.objectAt(i).next();
    }

    // Dikumpulkan dulu, supaya susunannya tidak dihitung ulang untuk setiap gambar
    function store(path: string, value: var): void {
        fresh[path] = value;
        if (!flush.running)
            flush.start();
    }

    Timer {
        id: flush

        interval: 120
        onTriggered: {
            root.known = Object.assign({}, root.known, root.fresh);
            root.fresh = {};
        }
    }

    Instantiator {
        id: workers

        model: 4

        QtObject {
            id: worker

            property string path: ""

            function next(): void {
                if (path !== "" || root.queue.length === 0)
                    return;
                path = root.queue[0];
                root.queue = root.queue.slice(1);
                giveUp.restart();
                quantizer.source = `file://${path}`;
            }

            function done(value: var): void {
                if (path === "")
                    return;
                giveUp.stop();
                root.store(path, value);
                path = "";
                Qt.callLater(next);
            }

            readonly property ColorQuantizer quantizer: ColorQuantizer {
                depth: 3
                rescaleSize: 64
                onColorsChanged: {
                    if (colors.length > 0)
                        worker.done(WallField.represent(Array.from(colors)));
                }
            }

            // File rusak tidak pernah memberi warna; jangan sampai menahan antrean. Gambar polos yang warnanya sama
            // persis dengan sebelumnya juga tidak mengirim sinyal.
            readonly property Timer giveUp: Timer {
                interval: 3000
                onTriggered: worker.done(WallField.represent(Array.from(worker.quantizer.colors)))
            }
        }
    }
}
