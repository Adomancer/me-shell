const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { test } = require('node:test');

const root = path.join(__dirname, '..');
const S = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(root, 'utils/Spectrum.js'), 'utf8'), S);
const plain = v => JSON.parse(JSON.stringify(v));

test('a narrow tone survives being squeezed into fewer columns', () => {
    for (const n of [160, 96, 80, 48, 7, 1])
        for (let at = 0; at < 160; at++) {
            const out = S.resample(Array.from({ length: 160 }, (_, i) => i === at ? 1 : 0), n);
            assert.equal(out.length, n);
            assert.equal(Math.max(...out), 1, `${at} in ${n}`);
        }
});

test('stretching keeps both ends and joins the values in between', () => {
    assert.deepEqual(plain(S.resample([0, 1], 3)), [0, 0.5, 1]);
    assert.deepEqual(plain(S.resample([], 5)), []);
    assert.deepEqual(plain(S.resample(undefined, 5)), []);
});

test('peaks jump up at once, fall faster and faster, and never sink below the level', () => {
    let s = S.fall(null, [1, 0.2], 0.01);
    assert.deepEqual(plain(s.peaks), [1, 0.2]);
    const seen = [1];
    for (let i = 0; i < 40; i++) {
        s = S.fall(s, [0.1, 0.2], 0.01);
        seen.push(s.peaks[0]);
    }
    assert.ok(seen[0] - seen[1] < seen[3] - seen[4]);
    assert.equal(seen.at(-1), 0.1);
    assert.equal(s.peaks[1], 0.2);
    assert.deepEqual(plain(S.fall(s, [0.5], 0.01).peaks), [0.5]);
});

test('lit clamps broken levels', () => {
    assert.deepEqual([-1, undefined, NaN, 0.5, 9].map(v => S.lit(v, 16)), [0, 0, 0, 8, 16]);
});

test('cava sends as many bars as the shell expects', () => {
    const read = f => fs.readFileSync(path.join(root, f), 'utf8');
    const bars = read('assets/cava/config').match(/^bars = (\d+)/m)[1];
    const range = read('assets/cava/config').match(/^ascii_max_range = (\d+)/m)[1];
    const service = read('services/Cava.qml');
    assert.equal(service.match(/int bars: (\d+)/)[1], bars);
    assert.equal(service.match(/int range: (\d+)/)[1], range);
});
