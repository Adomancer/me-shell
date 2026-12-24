const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { test } = require('node:test');

const load = (file, extra) => {
    const c = vm.createContext({});
    vm.runInContext(fs.readFileSync(path.join(__dirname, '../utils', file), 'utf8') + '\n' + extra, c);
    return c;
};
const D = load('DesktopLayout.js', 'this.TYPES = TYPES; this.PRESETS = PRESETS;');
const K = load('LockLayout.js', '');
const plain = v => JSON.parse(JSON.stringify(v));

test('a broken config becomes an empty desktop, never a crash', () => {
    for (const bad of [undefined, null, 'x', 5, {}, [], [null, 3, { id: 'nope' }]])
        assert.deepEqual(plain(D.normalize(bad)), []);
});

test('values are clamped and snapped', () => {
    const [it] = plain(D.normalize([{ id: 'clock', scale: 99, opacity: -1, x: 1.3, y: NaN, h: 'x', variant: 'x' }]));
    assert.deepEqual([it.scale, it.opacity, it.x, it.y, it.h, it.variant], [3, 0.2, 1.5, 4, 'center', 'row']);
});

test('one type can be placed more than once, each with its own uid', () => {
    let list = D.add(D.add([], 'note'), 'note');
    assert.deepEqual(plain(list.map(i => i.uid)), [1, 2]);
    list = D.update(list, 2, { text: 'dua', uid: 1, id: 'clock' });
    assert.deepEqual(plain(list.map(i => [i.uid, i.id, i.text])), [[1, 'note', 'Tulis apa saja di sini'], [2, 'note', 'dua']]);
    list = D.duplicate(list, 2);
    assert.equal(D.get(list, 3).text, 'dua');
    assert.deepEqual(plain(D.remove(list, 1).map(i => i.uid)), [2, 3]);
    assert.deepEqual(plain(D.raise(list, 1).map(i => i.uid)), [2, 3, 1]);
    assert.equal(D.add(list, 'nope'), list);
});

test('missing and repeated uids are replaced', () => {
    const uids = plain(D.normalize([{ id: 'note', uid: 2 }, { id: 'note', uid: 2 }, { id: 'note' }]).map(i => i.uid));
    assert.equal(new Set(uids).size, 3);
    assert.equal(uids[0], 2);
});

test('every preset survives saving and is recognised again', () => {
    for (const p of D.PRESETS) {
        const list = D.preset(p.id);
        assert.equal(list.length, p.items.length);
        assert.equal(D.presetOf(D.normalize(plain(list))), p.id);
        for (const [i, it] of plain(list).entries())
            assert.deepEqual([it.id, it.variant, it.scale, it.x, it.y], [p.items[i][0], p.items[i][1], p.items[i][2], p.items[i][5], p.items[i][6]], p.id);
    }
    assert.equal(D.presetOf([]), '');
});

test('dragging a corner scales away from the anchored side', () => {
    const at = (h, v) => ({ h, v, scale: 1 });
    assert.equal(D.resize(at('left', 'top'), 200, 100, 100, 0), 1.5);
    assert.equal(D.resize(at('right', 'top'), 200, 100, -100, 0), 1.5);
    assert.equal(D.resize(at('center', 'center'), 200, 100, 50, 0), 1.5);
    assert.equal(D.resize(at('left', 'top'), 200, 100, -500, 0), 0.5);
    assert.equal(D.resize(at('left', 'bottom'), 200, 100, 10, -100), 2);
});

test('desktop positions snap to half cells and may touch the edge', () => {
    assert.deepEqual(plain(K.drop(3, 58, 100, 40, 1920, 1080, 0.5, 0)), { h: 'left', v: 'top', x: 0, y: 1.5 });
    assert.deepEqual(plain(K.drop(3, 58, 100, 40, 1920, 1080)), { h: 'left', v: 'top', x: 1, y: 1 });
});

test('v2.0 settings become widgets', () => {
    const list = plain(D.fromLegacy({ clock: true, position: 'kanan bawah', visualizer: true, lyrics: true }));
    assert.deepEqual(list.map(i => i.id), ['visual', 'lyrics', 'clock', 'date', 'weather']);
    assert.ok(list.slice(2).every(i => i.h === 'right' && i.v === 'bottom'));
    assert.deepEqual(plain(D.fromLegacy({})), []);
});
