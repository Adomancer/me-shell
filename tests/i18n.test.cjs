const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { test } = require('node:test');

const root = path.join(__dirname, '..');
const read = file => fs.readFileSync(path.join(root, file), 'utf8');
const load = (file, expression) => {
    const context = vm.createContext({});
    vm.runInContext(read(file).replace('.pragma library', ''), context);
    return JSON.parse(JSON.stringify(vm.runInContext(expression, context)));
};
const files = ['modules', 'services', 'components'].flatMap(dir =>
    fs.readdirSync(path.join(root, dir), { recursive: true }).filter(f => f.endsWith('.qml')).map(f => path.join(dir, f)));

const catalog = load('utils/translations/en.js', 'TEXT');
// Words that are the same in both languages
const same = new Set(['Launcher', 'Password', 'Visualizer', 'Poster', 'Studio', 'Analog', 'Browsing', 'Pseudotile', 'Enter', 'Tab', 'PrtSc', 'April', 'September', 'November']);

// String literals in the first argument of every I18n.tr(...) call
function calls(source) {
    const found = [];
    for (let at = source.indexOf('I18n.tr('); at >= 0; at = source.indexOf('I18n.tr(', at + 1)) {
        for (let i = at + 8, depth = 0; depth >= 0; i++) {
            const c = source[i];
            if (c === '"') {
                const literal = source.slice(i).match(/^"(?:[^"\\]|\\.)*"/)[0];
                if (literal !== '""')
                    found.push(JSON.parse(literal));
                i += literal.length - 1;
            } else if ('([{'.includes(c))
                depth++;
            else if (')]}'.includes(c))
                depth--;
            else if (c === ',' && depth === 0)
                break;
        }
    }
    return found;
}

// Text kept in data tables and translated where it is shown
function tables() {
    const layout = file => load(file, 'TYPES.concat(PRESETS)').flatMap(t => [t.label, t.text, ...(t.variants || []).map(v => v[1])]);
    const accounting = read('utils/Usage.js');
    const names = name => JSON.parse(accounting.match(new RegExp('const ' + name + ' = (\\[.*\\]);'))[1]);
    return [
        ...layout('utils/DesktopLayout.js'),
        ...layout('utils/LockLayout.js'),
        ...load('utils/LockLayout.js', 'SIZE_NAMES'),
        ...load('modules/cheatsheet/labels.js', 'Object.values(LABELS).concat(Object.values(KEYS))'),
        ...Array.from(read('modules/cheatsheet/labels.js').matchAll(/tr\("([^"]+)"/g), m => m[1]),
        'Angka', 'Panah',
        ...load('utils/Usage.js', 'categoryDefinitions()').map(c => c.label),
        ...Array.from(accounting.matchAll(/new Error\("([^"]+)"\)/g), m => m[1]),
        ...names('months'),
        ...names('labels'),
        ...Array.from(read('services/Keybinds.qml').matchAll(/^ +label: "([^"]+)"/gm), m => m[1]),
        'Muat ulang shell',
        'cepat', 'lambat'
    ].filter(text => text && /[a-z]/i.test(text));
}

const used = new Set([...files.flatMap(file => calls(read(file))), ...tables()]);

test('every text the shell shows has an English translation', () => {
    assert.ok(used.size > 400, 'Only ' + used.size + ' texts found, the scan is broken');
    assert.deepEqual([...used].filter(text => !Object.hasOwn(catalog, text) && !same.has(text)), []);
});

test('the catalog has no leftovers', () => {
    assert.deepEqual(Object.keys(catalog).filter(text => !used.has(text)), []);
    assert.deepEqual([...same].filter(text => !used.has(text)), []);
});

test('translations keep their placeholders and edge spaces', () => {
    const slots = text => [...new Set(text.match(/%\d/g))].sort().join();
    for (const [text, translation] of Object.entries(catalog)) {
        const forms = [].concat(translation);
        assert.ok(forms.length === 1 || forms.length === 2, text);
        // The singular form may drop the count itself
        assert.equal(slots(forms.at(-1)), slots(text), text);
        for (const form of forms) {
            assert.ok(form.trim() !== '', text);
            assert.equal(/^ /.test(form), /^ /.test(text), text);
        }
    }
});

function translator(language) {
    const source = read('utils/I18n.qml');
    const body = name => source.match(new RegExp('^    function ' + name + '\\(.*\\{([\\s\\S]*?)^    \\}', 'm'))[1];
    return vm.runInNewContext(`({
        tr: function(text, ...args) {${body('tr')}},
        decimal: function(value) {${body('decimal')}}
    })`, { language, catalogs: { en: catalog } });
}

test('tr fills in values, picks the plural form, and passes unknown text through', () => {
    const en = translator('en');
    const id = translator('id');
    assert.equal(en.tr('Musik'), 'Music');
    assert.equal(id.tr('Musik'), 'Musik');
    assert.equal(en.tr('%1 tugas', 1), '1 task');
    assert.equal(en.tr('%1 tugas', 3), '3 tasks');
    assert.equal(id.tr('%1 tugas', 3), '3 tugas');
    assert.equal(en.tr('Baterai %1%', 80), 'Battery 80%');
    // Values are inserted as they are, even when they look like a placeholder
    assert.equal(en.tr('Terhubung ke %1', '$& %1'), 'Connected to $& %1');
    assert.equal(en.tr('Firefox'), 'Firefox');
    assert.equal(id.decimal(1.5), '1,5');
    assert.equal(en.decimal(1.5), '1.5');
});

test('the keybind list is translated without mixing up the groups', () => {
    const { build } = vm.runInNewContext(read('modules/cheatsheet/labels.js').replace('.pragma library', '') + ';({ build })');
    const bind = (key, description, dispatcher = 'exec', arg = 'x') => ({ key, description, dispatcher, arg, modmask: 64, submap: '' });
    const groups = JSON.parse(JSON.stringify(build([
        bind('T', 'Fokus tugas dan pemakaian'),
        bind('1', 'Ke workspace 1'),
        bind('2', 'Ke workspace 2'),
        bind('Q', '', 'killactive'),
        bind('E', '', 'exec', '/usr/bin/nautilus --new-window'),
        bind('F', 'My own bind')
    ], ['Fokus, tugas, dan pemakaian'], translator('en').tr)));
    assert.deepEqual(groups, {
        shell: [{ keys: ['Super', 'T'], label: 'Focus, tasks, and app usage' }],
        hypr: [
            { keys: ['Super', 'Number'], label: 'Go to workspace' },
            { keys: ['Super', 'Q'], label: 'Close window' },
            { keys: ['Super', 'E'], label: 'Run nautilus' },
            { keys: ['Super', 'F'], label: 'My own bind' }
        ]
    });
});
