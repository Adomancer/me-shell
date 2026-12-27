const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { test } = require('node:test');

const root = path.join(__dirname, '..');
const W = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(root, 'utils/WallField.js'), 'utf8'), W);
const plain = v => JSON.parse(JSON.stringify(v));
const make = (n, hue) => Array.from({ length: n }, (_, i) => ({ id: 'w' + i, h: hue(i), s: 0.5, l: (i * 7 % n) / n, neutral: i % 9 === 0 }));

test('the most colourful bucket speaks for the picture', () => {
    const c = W.represent([{ r: 0.1, g: 0.1, b: 0.1 }, { r: 0.1, g: 0.2, b: 0.9 }, { r: 0.8, g: 0.8, b: 0.8 }]);
    assert.ok(!c.neutral && Math.abs(c.h - 0.65) < 0.03);
    assert.ok(W.represent([{ r: 0.5, g: 0.5, b: 0.52 }]).neutral);
    assert.ok(W.represent([]).neutral);
});

test('every wallpaper gets its own spot, however uneven the collection', () => {
    for (const n of [0, 1, 2, 9, 50, 185, 1200])
        for (const hue of [i => i / Math.max(1, n), () => 0.6, () => 0, () => 0.999, i => i % 5 ? 0.08 : 0.6]) {
            const f = plain(W.arrange(make(n, hue)));
            const seen = Object.values(f.spots).map(s => s.col + ',' + s.row);
            assert.equal(seen.length, n);
            assert.equal(new Set(seen).size, n);
            assert.ok(Object.values(f.spots).every(s => s.col >= 0 && s.col < f.cols && s.row >= 0 && s.row < f.rows));
        }
});

test('hues run from left to right and light sits above dark', () => {
    const items = make(120, i => (i * 37 % 120) / 120);
    const f = W.arrange(items);
    for (const a of items)
        for (const b of items) {
            const p = f.spots[a.id];
            const q = f.spots[b.id];
            if (!a.neutral && !b.neutral && p.col < q.col)
                assert.ok(a.h <= b.h);
            if (p.col === q.col && p.row < q.row)
                assert.ok(a.l <= b.l);
            if (a.neutral && !b.neutral)
                assert.ok(p.col < q.col);
        }
});

test('arrow keys reach every dot and stop at the edges', () => {
    const items = make(185, i => Math.pow(i / 185, 3));
    const f = W.arrange(items);
    const ids = items.map(i => i.id);
    const seen = new Set([ids[0]]);
    const queue = [ids[0]];
    while (queue.length) {
        const id = queue.pop();
        for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
            const next = W.step(f, ids, id, dx, dy);
            if (!seen.has(next)) {
                seen.add(next);
                queue.push(next);
            }
        }
    }
    assert.equal(seen.size, ids.length);
    assert.equal(W.step(f, [], 'nope', 1, 0), '');
    assert.equal(W.step(f, ['w1'], 'w1', 1, 0), 'w1');
});

test('the pointer picks the closest dot within reach', () => {
    const f = { spots: { a: { col: 0, row: 0 }, b: { col: 3, row: 0 } } };
    assert.equal(W.nearest(f, ['a', 'b'], 2.4, 0.2, 1.5), 'b');
    assert.equal(W.nearest(f, ['a'], 2.4, 0.2, 1.5), '');
});

test('the compiled halftone shader ships with the shell', () => {
    assert.ok(fs.statSync(path.join(root, 'assets/shaders/halftone.frag.qsb')).size > 0);
});
