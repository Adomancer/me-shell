const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { test } = require('node:test');

const M = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../utils/Matrix.js'), 'utf8') + '\nthis.FONT = FONT; this.ICONS = ICONS;', M);
const key = c => `${c.x},${c.y}`;
const ends = moves => new Set(moves.filter(m => m.s1 === 1).map(m => `${m.x1},${m.y1}`));

test('the font covers printable ASCII with five columns each', () => {
    assert.equal(M.FONT.length, 95);
    for (const cols of M.FONT) {
        assert.equal(cols.length, 5);
        for (const bits of cols)
            assert.ok(bits >= 0 && bits < 128);
    }
});

test('icons are seven rows of dots', () => {
    for (const rows of Object.values(M.ICONS)) {
        assert.equal(rows.length, 7);
        assert.match(rows.join(''), /^[.#]+$/);
    }
});

test('every clock value has the same width, so the clock never shifts', () => {
    const widths = new Set();
    for (let h = 0; h < 24; h++)
        for (let m = 0; m < 60; m++)
            widths.add(M.text(`${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`).w);
    assert.equal(widths.size, 1);
});

test('only the colon of a clock uses the accent', () => {
    assert.equal(M.text('12:06').cells.filter(c => c.t === 1).length, 8);
    assert.equal(M.text('1206').cells.filter(c => c.t === 1).length, 0);
});

test('level keeps its width and lights the bar in proportion', () => {
    const lit = v => M.level('volume', v, false).cells.filter(c => c.t === 1).length;
    assert.equal(lit(0), 0);
    assert.equal(lit(0.5), 36);
    assert.equal(lit(1), 72);
    assert.equal(lit(3), 72);
    assert.equal(new Set([0, 0.07, 0.5, 1].map(v => M.level('volume', v, false).w)).size, 1);
    assert.equal(M.level('muted', 0.5, true).cells.every(c => c.t === 2), true);
});

test('titles are folded, checked and shortened', () => {
    assert.equal(M.fold('Beyoncé – “Déjà Vu”…'), 'Beyonce - "Deja Vu"...');
    assert.equal(M.supported('Beyoncé'), true);
    assert.equal(M.supported('29°'), true);
    assert.equal(M.supported('夜に駆ける'), false);
    assert.equal(M.fit('Short', 100), 'Short');
    const s = M.fit('A very long song title that cannot fit in the bar', 90);
    assert.ok(s.endsWith('..'));
    assert.ok(M.text(s).w <= 90);
});

test('plan ends exactly on the target and starts exactly on the source', () => {
    const frames = [M.text('12:59'), M.text('13:00'), M.level('volume', 0.4, false), M.text('Song'), { w: 0, cells: [] }];
    for (const a of frames)
        for (const b of frames) {
            const moves = M.plan(a.cells, b.cells);
            assert.deepEqual(ends(moves), new Set(b.cells.map(key)));
            const starts = new Set(moves.filter(m => m.s0 === 1).map(m => `${m.x0},${m.y0}`));
            assert.deepEqual(starts, new Set(a.cells.map(key)));
        }
});

test('dots that are already in place do not move', () => {
    const a = M.text('12:06').cells;
    assert.ok(M.plan(a, a).every(m => m.x0 === m.x1 && m.y0 === m.y1 && m.s0 === 1 && m.s1 === 1));
    const minute = M.plan(a, M.text('12:07').cells);
    assert.ok(minute.filter(m => m.x0 !== m.x1 || m.y0 !== m.y1).length < 20);
});

test('progress runs from 0 to 1 for every column', () => {
    for (const x of [-20, 0, 20]) {
        assert.equal(M.progress(0, x, 20), 0);
        assert.equal(M.progress(1, x, 20), 1);
    }
    assert.ok(M.progress(0.4, -20, 20) > M.progress(0.4, 20, 20));
});
