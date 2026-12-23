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
    assert.deepEqual(lines, [{ time: 10.5, text: 'ulang' }, { time: 20, text: '' }, { time: 30, text: 'ulang' }, { time: 62.345, text: 'satu dua' }]);
    assert.equal(L.parse('[offset:+500]\n[00:10.00]a')[0].time, 9.5);
    assert.deepEqual(plain(L.parse(null)), []);
});

test('indexAt finds the line being sung', () => {
    const lines = [{ time: 1 }, { time: 5 }, { time: 9 }];
    assert.deepEqual([0, 1, 4.9, 5, 100].map(t => L.indexAt(lines, t)), [-1, 0, 0, 1, 2]);
    assert.equal(L.indexAt([], 3), -1);
});
