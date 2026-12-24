const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { test } = require('node:test');

const L = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../utils/LockLayout.js'), 'utf8') + '\nthis.TYPES = TYPES; this.PRESETS = PRESETS;', L);
const plain = v => JSON.parse(JSON.stringify(v));
const ids = list => plain(list.map(i => i.id));

test('an empty or broken config falls back to the calm preset', () => {
    for (const bad of [undefined, null, [], 'x', 5, {}])
        assert.equal(L.presetOf(L.normalize(bad)), 'calm');
});

test('the password field can never be missing or removed', () => {
    assert.ok(L.has(L.normalize([{ id: 'clock' }]), 'password'));
    assert.ok(L.has(L.normalize([{ id: 'nope' }, null, 3]), 'password'));
    assert.ok(L.has(L.remove(L.preset('calm'), 'password'), 'password'));
    assert.ok(!L.has(L.remove(L.preset('calm'), 'music'), 'music'));
    for (const p of L.PRESETS)
        assert.ok(L.has(L.preset(p.id), 'password'), p.id);
});

test('invalid fields are replaced and duplicates dropped', () => {
    const [clock] = L.normalize([{ id: 'clock', h: 'up', v: 7, x: NaN, y: 'a', size: 9, variant: 'zzz' }, { id: 'clock', x: 5 }]);
    assert.deepEqual(plain(clock), { id: 'clock', h: 'center', v: 'top', x: 0, y: 6, size: 1, variant: 'row', text: '' });
    assert.deepEqual(ids(L.normalize([{ id: 'clock' }, { id: 'clock' }])), ['clock', 'password']);
    assert.equal(L.normalize([{ id: 'note', text: 'x'.repeat(999) }])[0].text.length, 200);
});

test('add, update, and presetOf', () => {
    const calm = L.preset('calm');
    const more = L.add(calm, 'weather');
    assert.equal(more.length, calm.length + 1);
    assert.equal(L.add(more, 'weather').length, more.length);
    assert.equal(L.presetOf(more), '');
    assert.equal(L.get(L.update(more, 'weather', { variant: 'days' }), 'weather').variant, 'days');
    assert.equal(L.presetOf(L.preset('poster').reverse()), 'poster');
});

test('a dropped item stays where it snapped, on every screen shape', () => {
    for (const [sw, sh] of [[1920, 1080], [2560, 1440], [1366, 768], [3440, 1440], [1080, 1920]]) {
        const c = L.cell(sh);
        for (const [w, h] of [[300, 48], [90, 30], [433, 127]])
            for (let x = 0; x <= sw - w; x += 97)
                for (let y = 0; y <= sh - h; y += 83) {
                    const at = L.drop(x, y, w, h, sw, sh);
                    const p = L.place(at, w, h, sw, sh);
                    assert.ok(Math.abs(p.x - x) <= c + 0.01 && Math.abs(p.y - y) <= c + 0.01, 'moves at most one cell');
                    assert.ok(p.x >= 0 && p.y >= 0 && p.x + w <= sw + 0.01 && p.y + h <= sh + 0.01, 'inside the screen');
                }
    }
});

test('an item keeps its edge when its content grows', () => {
    const right = L.drop(1700, 1000, 180, 40, 1920, 1080);
    assert.equal(right.h, 'right');
    const a = L.place(right, 180, 40, 1920, 1080);
    const b = L.place(right, 400, 40, 1920, 1080);
    assert.equal(a.x + 180, b.x + 400);
});

test('a new item looks for a free spot, and gives up quietly when there is none', () => {
    const taken = [{ x: 0, y: 0, w: 960, h: 1080 }];
    const it = L.item({ id: 'system' });
    const p = L.place(L.free(it, 300, 100, taken, 1920, 1080), 300, 100, 1920, 1080);
    assert.ok(!L.overlaps({ ...p, w: 300, h: 100 }, taken[0]));
    const full = L.free(it, 300, 100, [{ x: 0, y: 0, w: 1920, h: 1080 }], 1920, 1080);
    assert.deepEqual(plain(full), { h: 'left', v: 'top', x: 1, y: 1 });
});
