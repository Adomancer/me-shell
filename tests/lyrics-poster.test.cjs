const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const P = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../utils/LyricsPoster.js'), 'utf8') + '\nthis.STEP = STEP; this.LEAD = LEAD;', P);
const plain = v => JSON.parse(JSON.stringify(v));
const measure = t => t.length * 0.55;
const lay = (text, align = 'center') => {
    const words = P.pieces({ time: 10, text });
    return { words, spots: P.layout(words, measure, 760, 260, 130, align) };
};

test('word timing is kept as it is', () => {
    const words = [{ time: 1, end: 2, text: 'hey ' }, { time: 2, end: 3, text: 'you' }];
    assert.deepEqual(plain(P.pieces({ time: 1, text: 'hey you', words })), words);
});

test('without word timing the words follow each other quickly from the start of the line', () => {
    const p = P.pieces({ time: 10, text: 'satu dua tiga' });
    assert.deepEqual(plain(p.map(w => w.text)), ['satu ', 'dua ', 'tiga']);
    assert.equal(p[0].time, 10);
    assert.ok(Math.abs(p[2].time - 10 - 2 * P.STEP) < 1e-9);
});

test('an empty line becomes a note, and text without spaces is cut in pairs', () => {
    assert.equal(P.pieces({ time: 0, text: '' })[0].text, '♪');
    assert.equal(P.pieces(null)[0].text, '♪');
    assert.deepEqual(plain(P.pieces({ time: 0, text: '君の名前は' }).map(w => w.text)), ['君の', '名前', 'は']);
});

test('every word stays inside the box, short or long', () => {
    for (const text of ['Hey', 'I want it that way', 'word '.repeat(30).trim(), 'supercalifragilisticexpialidocious'.repeat(3)]) {
        const { words, spots } = lay(text);
        assert.equal(spots.length, words.length);
        for (const s of spots) {
            assert.ok(s.x >= -0.01 && s.x + s.width <= 760.01, text);
            assert.ok(s.y >= -0.01 && s.y + s.size * P.LEAD <= 260.01, text);
            assert.ok(s.size > 0 && s.size <= 130);
        }
    }
});

test('words in a row do not overlap', () => {
    const { spots } = lay('the quick brown fox jumps over the lazy dog tonight');
    for (let i = 1; i < spots.length; i++)
        if (spots[i].row === spots[i - 1].row)
            assert.ok(spots[i].x >= spots[i - 1].x + spots[i - 1].width);
});

test('a word cut into pieces stays on one row', () => {
    const words = ['I ', "don", "'t ", 'want ', 'to ', 'say ', 'good', 'bye ', 'to ', 'you'].map((text, i) => ({ time: i, end: i + 1, text }));
    const s = P.layout(words, measure, 760, 260, 130, 'left');
    assert.equal(s[1].row, s[2].row);
    assert.equal(s[6].row, s[7].row);
    assert.ok(s[9].row > 0);
});

test('rows follow the side the widget is anchored to', () => {
    assert.equal(lay('Hey', 'left').spots[0].x, 0);
    const r = lay('Hey', 'right').spots[0];
    assert.ok(Math.abs(r.x + r.width - 760) < 0.01);
    assert.deepEqual(plain(P.layout([], measure, 760, 260, 130, 'left')), []);
});

const text = b => Array.from({ length: b.rows }, (_, r) => b.cells.slice(r * b.cols, (r + 1) * b.cols).map(c => c.glyph || ' ').join('').trim()).filter(Boolean);

test('the flap board wraps whole words and uses the largest board that fits', () => {
    const b = P.board(P.pieces({ time: 0, text: 'Paint the night until it sings' }), 'center');
    assert.equal(b.cols, 20);
    assert.equal(b.cells.length, b.cols * b.rows);
    assert.deepEqual(plain(text(b)), ['PAINT THE NIGHT', 'UNTIL IT SINGS']);
    assert.equal(b.cells.find(c => c.glyph === 'U').word, 3);
});

test('a longer line gets a finer board, and one that never fits is cut', () => {
    assert.ok(P.board(P.pieces({ time: 0, text: 'word '.repeat(18) }), 'left').cols > 20);
    for (const t of ['word '.repeat(90), 'x'.repeat(400)]) {
        const b = P.board(P.pieces({ time: 0, text: t }), 'right');
        assert.equal(b.cells.length, b.cols * b.rows);
    }
});

test('board rows follow the side the widget is anchored to', () => {
    const at = a => P.board(P.pieces({ time: 0, text: 'Hey' }), a).cells.findIndex(c => c.glyph) % 20;
    assert.deepEqual([at('left'), at('center'), at('right')], [0, 8, 17]);
});
