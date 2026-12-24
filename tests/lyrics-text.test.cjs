const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { test } = require('node:test');

const L = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../utils/LyricsText.js'), 'utf8'), L);
const plain = v => JSON.parse(JSON.stringify(v));
const first = (a, t) => { const q = L.queries(a, t)[0]; return [q.artist, q.title]; };

test('YouTube titles are reduced to artist and song', () => {
    assert.deepEqual(first('ColdplayVEVO', 'Coldplay - Yellow (Official Video)'), ['Coldplay', 'Yellow']);
    assert.deepEqual(first("Musica Studio's", 'NOAH - Separuh Aku (Official Music Video)'), ['NOAH', 'Separuh Aku']);
    assert.deepEqual(first('Tulus - Topic', 'Hati-Hati di Jalan'), ['Tulus', 'Hati-Hati di Jalan']);
    assert.deepEqual(first('Label', 'Mahalini - Sial (Official Music Video) | Label'), ['Mahalini', 'Sial']);
    assert.deepEqual(first('x', 'Tulus - Diri [Lirik Video] 🎵'), ['Tulus', 'Diri']);
    assert.deepEqual(first('x', 'Alan Walker - Faded Official Video HD'), ['Alan Walker', 'Faded']);
    assert.deepEqual(first('x', 'A feat. B - Song'), ['A', 'Song']);
});

test('Japanese channels put the song in corner brackets', () => {
    assert.deepEqual(first('Ayase / YOASOBI', 'YOASOBI「アイドル」 Official Music Video'), ['YOASOBI', 'アイドル']);
    assert.deepEqual(first('Ado', '『唱』'), ['Ado', '唱']);
});

test('Japanese titles with members, collaborations, and a channel suffix', () => {
    const q = plain(L.queries('THE FIRST TAKE', 'KANA-BOON（谷口鮪）×  ネクライトーキー（もっさ） -  ないものねだり / THE FIRST TAKE'));
    assert.deepEqual(q.slice(0, 2), [{ q: 'KANA-BOON ないものねだり THE FIRST TAKE', title: 'ないものねだり', loose: true }, { artist: 'KANA-BOON', title: 'ないものねだり' }]);
    assert.deepEqual(first('Ayase / YOASOBI', '夜に駆ける / YOASOBI'), ['YOASOBI', '夜に駆ける']);
    assert.deepEqual(first('(G)I-DLE', 'Queencard'), ['(G)I-DLE', 'Queencard']);
});

test('titles from regular players stay as they are', () => {
    assert.deepEqual(first('YOASOBI', '夜に駆ける'), ['YOASOBI', '夜に駆ける']);
    assert.deepEqual(first('Queen', 'Bohemian Rhapsody - Remastered 2011'), ['Queen', 'Bohemian Rhapsody']);
    assert.deepEqual(first('Oasis', "Don't Look Back in Anger (Live)"), ['Oasis', "Don't Look Back in Anger (Live)"]);
    assert.deepEqual(first('The Buggles', 'Video Killed the Radio Star'), ['The Buggles', 'Video Killed the Radio Star']);
    assert.deepEqual(first('Taylor Swift', 'Video'), ['Taylor Swift', 'Video']);
    assert.deepEqual(first('Lauv', 'Paris in the Rain, Pt. 2'), ['Lauv', 'Paris in the Rain, Pt. 2']);
});

test('a reversed "song - artist" title is tried too, free search comes last', () => {
    const q = plain(L.queries('Some Channel', 'Separuh Aku - NOAH'));
    assert.ok(q.some(o => o.artist === 'NOAH' && o.title === 'Separuh Aku'));
    assert.equal(q[q.length - 1].loose, true);
    assert.equal(L.queries('Coldplay', 'Coldplay - Yellow').length, 2);
    assert.deepEqual(plain(L.queries('', '')), []);
});

const hit = (id, trackName, duration, synced, more) => Object.assign({ id, trackName, artistName: 'NOAH', duration, syncedLyrics: synced ? '[00:01.00] ' + id : null, plainLyrics: 'p' + id }, more);

test('pick prefers synced lyrics with the closest duration', () => {
    const list = [hit(1, 'Separuh Aku', 266, true), hit(2, 'Separuh Aku', 261, true), hit(3, 'Separuh Aku', 260, false)];
    const q = { artist: 'NOAH', title: 'Separuh Aku' };
    assert.equal(L.pick(list, q, 260).synced, '[00:01.00] 2');
    assert.equal(L.pick([list[2]], q, 260).plain, 'p3');
    assert.equal(L.pick(list, q, 0).synced, '[00:01.00] 1');
});

test('pick rejects other songs and other recordings', () => {
    const q = { artist: 'NOAH', title: 'Separuh Aku' };
    assert.equal(L.pick([hit(1, 'Yang Terdalam', 260, true)], q, 260), null);
    assert.equal(L.pick([hit(1, 'Separuh Aku', 400, true)], q, 260), null);
    assert.equal(L.pick({ message: 'x' }, q, 260), null);
    const loose = { q: 'NOAH - Separuh Aku', title: '', loose: true };
    assert.ok(L.pick([hit(1, 'Separuh Aku', 262, true)], loose, 260));
    assert.equal(L.pick([hit(1, 'Separuh Aku', 270, true)], loose, 260), null);
    assert.equal(L.pick([hit(1, 'Separuh Aku', 262, true)], loose, 0), null);
    assert.equal(L.pick([hit(1, 'Separuh Aku', 260, true, { artistName: 'Lain' })], loose, 260), null);
});

test('parse reads repeated stamps, offset, word stamps, and empty lines', () => {
    const lines = plain(L.parse('[ar:x]\n[00:10.50][00:30.00] ulang\r\n[00:20.00]\n[01:02.345]<01:02.345> satu <01:03.00> dua\nbukan lirik'));
    assert.deepEqual(lines, [{ time: 10.5, text: 'ulang' }, { time: 20, text: '' }, { time: 30, text: 'ulang' }, { time: 62.345, text: 'satu dua', end: 64, words: [{ time: 62.345, end: 63, text: 'satu ' }, { time: 63, end: 64, text: 'dua' }] }]);
    assert.equal(L.parse('[offset:+500]\n[00:10.00]a')[0].time, 9.5);
    assert.deepEqual(plain(L.parse(null)), []);
});

test('indexAt finds the line being sung', () => {
    const lines = [{ time: 1 }, { time: 5 }, { time: 9 }];
    assert.deepEqual([0, 1, 4.9, 5, 100].map(t => L.indexAt(lines, t)), [-1, 0, 0, 1, 2]);
    assert.equal(L.indexAt([], 3), -1);
});

test('parseYrc keeps word times, brackets inside words, and skips credits', () => {
    const lines = plain(L.parseYrc('{"t":0,"c":[{"tx":"x"}]}\n[0,900](0,900,0)作词 : Ayase\n[1000,2000](1000,500,0)Look (1500,250,0)(oh)(1750,60,0) (1810,1190,0)stars\nrusak'));
    assert.deepEqual(lines, [{ time: 1, text: 'Look (oh) stars', end: 3, words: [{ time: 1, end: 1.5, text: 'Look ' }, { time: 1.5, end: 1.75, text: '(oh) ' }, { time: 1.81, end: 3, text: 'stars' }] }]);
    assert.deepEqual(plain(L.parseYrc(null)), []);
});

const texts = ['baris pertama', 'baris kedua', 'reff di sini', 'baris ketiga', 'baris keempat', 'reff di sini', 'penutup lagu', 'selesai sudah'];
const worded = texts.map((text, i) => ({ time: 10 + i * 5, text, end: 13 + i * 5, words: [{ time: 10 + i * 5, end: 13 + i * 5, text }] }));

test('align moves words to the timing of the recording being played', () => {
    const lines = texts.map((text, i) => ({ time: 22 + i * 5 + (i === 2 ? 2 : 0), text: text.toUpperCase() + '!' }));
    const out = L.align(worded, lines, false);
    assert.equal(out[0].time, 22);
    // Satu baris yang meleset di sumbernya tidak menular
    assert.equal(out[2].time, 32);
    assert.equal(out[2].words[0].end, 35);
    assert.equal(L.align(worded, lines, true)[0].time, 10);
});

test('align follows an extra break in the middle', () => {
    const many = Array.from({ length: 20 }, (_, i) => ({ time: i * 4, text: 'baris nomor ' + 'abcdefghijklmnopqrst'[i], end: i * 4 + 3, words: [{ time: i * 4, end: i * 4 + 3, text: 'x' }] }));
    const lines = many.map((l, i) => ({ time: l.time + (i < 10 ? 2 : 17), text: l.text }));
    const out = L.align(many, lines, false).filter(l => l.text);
    assert.deepEqual([out[0].time, out[9].time, out[10].time, out[19].time], [2, 38, 57, 93]);
});

test('align refuses lyrics of another song', () => {
    assert.equal(L.align(worded, texts.map((_, i) => ({ time: i, text: 'lain sekali ' + i })), true), null);
    assert.equal(L.align(worded, texts.map((text, i) => ({ time: i % 2 ? i * 9 : i * 2, text })), false), null);
});

test('a long instrumental break gets an empty line', () => {
    const out = plain(L.withBreaks([worded[0], { ...worded[1], time: 40 }]));
    assert.deepEqual(out[1], { time: 14, text: '' });
    assert.equal(L.withBreaks(worded).length, worded.length);
});

test('pickSong wants the same title, artist, and recording', () => {
    const song = (id, name, ar, dt) => ({ id, name, ar: [{ name: ar }], dt });
    const list = [song(1, 'Yellow', 'Cover Band', 267000), song(2, 'Yellow (Live)', 'Coldplay', 267000), song(3, 'Yellow', 'Coldplay', 290000), song(4, 'Yellow', 'Coldplay', 266800)];
    assert.equal(L.pickSong(list, 'Coldplay', 'Yellow', 267).id, 4);
    assert.equal(L.pickSong(list, 'Coldplay', 'Yellow', 500), null);
    assert.equal(L.pickSong(list, 'Coldplay', 'Yellow', 340), null);
    assert.equal(L.pickSong(list, 'Coldplay', 'Yellow', 340, true).id, 3);
    assert.equal(L.pickSong(list, 'Coldplay', 'Clocks', 267), null);
    assert.equal(L.pickSong(undefined, 'Coldplay', 'Yellow', 267), null);
});

test('sung goes from 0 to 1 over a word', () => {
    assert.deepEqual([0, 1, 2, 3, 9].map(t => L.sung({ time: 1, end: 3 }, t)), [0, 0, 0.5, 1, 1]);
    assert.equal(L.sung({ time: 1, end: 1 }, 1), 1);
});
