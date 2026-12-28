const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { test } = require('node:test');

const C = vm.createContext({});
vm.runInContext(fs.readFileSync(path.join(__dirname, '..', 'utils/Cover.js'), 'utf8'), C);

const screen = { x: 1920, y: 0, width: 1920, height: 1080 };
const win = (x, y, w, h, more) => ({ at: [1920 + x, y], size: [w, h], floating: false, hidden: false, ...more });

test('one tiled window, or several side by side, cover the desktop', () => {
    assert.equal(C.covered([win(6, 42, 1908, 1032)], screen), true);
    assert.equal(C.covered([win(6, 42, 950, 1032), win(964, 42, 950, 512), win(964, 562, 950, 512)], screen), true);
});

test('an empty workspace, floating windows, and grouped tabs in the back do not', () => {
    assert.equal(C.covered([], screen), false);
    assert.equal(C.covered([win(6, 42, 1908, 1032, { floating: true })], screen), false);
    assert.equal(C.covered([win(6, 42, 950, 1032), win(6, 42, 950, 1032, { hidden: true })], screen), false);
});

test('only the part on this screen counts', () => {
    assert.equal(C.covered([win(-1914, 42, 1908, 1032)], screen), false);
    assert.equal(C.covered([win(-954, 42, 1908, 1032), win(962, 42, 1908, 1032)], screen), true);
    assert.equal(C.covered([win(962, 42, 1908, 1032)], screen), false);
});

test('windows without data yet and a screen without size are not covered', () => {
    assert.equal(C.covered([null, undefined, {}], screen), false);
    assert.equal(C.covered([win(0, 0, 10, 10)], { x: 0, y: 0, width: 0, height: 0 }), false);
});
