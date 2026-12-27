const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { test } = require('node:test');

const T = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '../utils/Tuner.js'), 'utf8'), T);
const scale = (...a) => JSON.parse(JSON.stringify(T.scale(...a)));

test('the day has a mark per quarter, a taller one per hour, and a long one every six hours', () => {
    assert.deepEqual(scale('day', 0), { count: 96, mid: 4, major: 24 });
});

test('songs and timers get round steps that never crowd the bar', () => {
    assert.deepEqual(scale('music', 200), { count: 100, mid: 5, major: 30 });
    assert.deepEqual(scale('focus', 25 * 60), { count: 150, mid: 6, major: 30 });
    assert.deepEqual(scale('music', 3600), { count: 60, mid: 5, major: 30 });
    for (let s = 1; s <= 30 * 3600; s += 7)
        assert.ok(scale('music', s).count <= 160, `${s}`);
});

test('an unknown length has no marks', () => {
    for (const s of [0, -1, NaN, undefined])
        assert.equal(scale('music', s).count, 0);
});
