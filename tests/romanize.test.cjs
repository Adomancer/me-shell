const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { test } = require('node:test');

const R = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../utils/Romanize.js'), 'utf8'), R);
const plain = v => JSON.parse(JSON.stringify(v));
const src = (...t) => ({ lines: t.map((text, i) => ({ time: i, text })), plain: [] });
// Satu token per huruf, masing-masing satu detik
const sung = text => ({ time: 0, text, end: text.length, words: text.split('').map((c, i) => ({ time: i, end: i + 1, text: c })) });
const spans = (text, known) => plain(R.convertLine(sung(text), known)).words.map(w => [w.text.trim(), Math.round(w.time * 10) / 10, Math.round(w.end * 10) / 10]);

test('only text in other scripts is asked for, once, by language', () => {
    assert.deepEqual(plain(R.missing(src('I love you', "C'est la vie, déjà", '♪', ''), {})), []);
    assert.deepEqual(plain(R.missing(src('BABY WHY YOU そんなに GO WAY?', 'そんなに', '東京', '사랑해'), {})), [{ lang: 'ja', items: ['そんなに', '東京'] }, { lang: 'other', items: ['사랑해'] }]);
    assert.deepEqual(plain(R.missing(src('故事的小黄花', 'Группа крови'), {})), [{ lang: 'other', items: ['故事的小黄花', 'Группа крови'] }]);
    assert.deepEqual(plain(R.missing(src('東京'), { '東京': 'x' })), []);
});

// Keluaran MeCab: kata/jenis/subjenis/pengucapan
const mecab = (...lines) => lines.map(l => l.split(' ').map(w => w.split('/').join('\t') + '\n').join('') + 'EOS\n').join('');
const read = (text, output) => plain(R.answer({ lang: 'ja', items: [text] }, mecab(output)))[text];

test('Japanese words, particles, and joined endings', () => {
    assert.deepEqual(read('僕は東京へ行く', '僕/名詞/代名詞/ボク は/助詞/係助詞/ワ 東京/名詞/固有名詞/トーキョー へ/助詞/格助詞/エ 行く/動詞/自立/イク'), [['boku', 0, 1], ['wa', 1, 2], ['tōkyō', 2, 4], ['e', 4, 5], ['iku', 5, 7]]);
    assert.deepEqual(read('空が 沈み出した', '空/名詞/一般/ソラ が/助詞/格助詞/ガ 沈み/動詞/自立/シズミ 出し/動詞/非自立/ダシ た/助動詞/*/タ'), [['sora', 0, 1], ['ga', 1, 2], ['shizumidashita', 3, 8]]);
    assert.deepEqual(read('「さよなら」だけだった', '「/記号/括弧開/「 さよなら/感動詞/*/サヨナラ 」/記号/括弧閉/」 だけ/助詞/副助詞/ダケ だっ/助動詞/*/ダッ た/助動詞/*/タ'), [['“sayonara”', 0, 5], ['dake', 6, 8], ['datta', 8, 11]]);
    assert.deepEqual(read('一人', '一/名詞/数/イチ 人/名詞/接尾/ニン'), [['hitori', 0, 2]]);
    assert.equal(R.answer({ lang: 'ja', items: ['一', '二'] }, mecab('一/名詞/数/イチ')), null);
    assert.equal(R.answer({ lang: 'ja', items: ['一'] }, ''), null);
});

test('Korean without hyphens', () => {
    assert.deepEqual(plain(R.answer({ lang: 'other', items: ['8월에도 마음은'] }, '8wol-edo ma-eum-eun\n')), { '8월에도 마음은': '8woledo maeumeun' });
    assert.equal(R.convertLine({ time: 0, text: '8월' }, { '8월': '8wol' }).text, '8wol');
});

test('kana spelling', () => {
    const cases = { 'チョット': 'chotto', 'マッチャ': 'matcha', 'ファンキー': 'fankī', 'シンヤ': "shin'ya", 'ソンナニ': 'sonnani', 'ウィスキー': 'wisukī', 'パーティ': 'pāti', 'キャッ': 'kya', 'きゅう': 'kyuu', 'ジュース': 'jūsu' };
    for (const k in cases)
        assert.equal(R.romaji(k), cases[k]);
});

test('other scripts keep pinyin tones and drop stacked marks', () => {
    const chunk = { lang: 'other', items: ['สวัสดี', '故事，'] };
    assert.deepEqual(plain(R.answer(chunk, 's̄wạs̄dī\ngù shì,\n')), { 'สวัสดี': 'swasdi', '故事，': 'gù shì,' });
    assert.equal(R.answer(chunk, 'swasdi\n'), null);
    assert.equal(R.answer(chunk, ''), null);
});

test('Latin words stay as written', () => {
    const line = R.convertLine({ time: 1, text: 'BABY WHY YOU そんなに GO WAY?' }, { 'そんなに': 'sonnani' });
    assert.deepEqual(plain(line), { time: 1, text: 'BABY WHY YOU sonnani GO WAY?' });
    assert.equal(R.convertLine({ time: 0, text: '東京' }, { '東京': 'tōkyō' }).text, 'Tōkyō');
    // Belum ada bacaannya: tetap aslinya
    assert.equal(R.convertLine({ time: 0, text: '東京' }, {}).text, '東京');
    assert.deepEqual(plain(R.convert({ lines: [], plain: ['東京', 'yeah'] }, { '東京': 'tōkyō' }).plain), ['Tōkyō', 'yeah']);
});

test('word timing follows the place of each word', () => {
    assert.deepEqual(spans('君だって ね', { '君だって ね': [['kimi', 0, 1], ['datte', 1, 4], ['ne', 5, 6]] }), [['Kimi', 0, 1], ['datte', 1, 4], ['ne', 5, 6]]);
    assert.deepEqual(spans('oh 君は', { '君は': [['kimi', 0, 1], ['wa', 1, 2]] }), [['Oh', 0, 2], ['kimi', 3, 4], ['wa', 4, 5]]);
});

test('word timing in Korean, Chinese, and Russian', () => {
    assert.deepEqual(spans('보고 싶다', { '보고 싶다': 'bogo sipda' }), [['Bogo', 0, 2], ['sipda', 3, 5]]);
    assert.deepEqual(spans('故事的小黄花', { '故事的小黄花': 'gù shì de xiǎo huáng huā' }), [['Gù', 0, 1], ['shì', 1, 2], ['de', 2, 3], ['xiǎo', 3, 4], ['huáng', 4, 5], ['huā', 5, 6]]);
    assert.deepEqual(spans('на ней', { 'на ней': 'na ney' }), [['Na', 0, 2], ['ney', 3, 6]]);
});
