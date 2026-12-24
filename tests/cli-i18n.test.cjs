const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { test } = require('node:test');

const root = path.join(__dirname, '..');
const cli = path.join(root, 'scripts/me-shell');
const source = fs.readFileSync(cli, 'utf8');

const dump = spawnSync('bash', ['-c', '. "$1"; for k in "${!EN[@]}"; do printf "%s\\0%s\\0" "$k" "${EN[$k]}"; done', 'sh', path.join(root, 'scripts/en.sh')], { encoding: 'utf8' });
const flat = dump.stdout.split('\0').slice(0, -1);
const catalog = new Map(flat.flatMap((text, i) => i % 2 ? [] : [[text, flat[i + 1]]]));

// Texts that read the same in English, or that are shown as they are in both languages
const same = new Set(['Log: %s', 'Restart', 'Update', 'Uninstall', 'uninstall', 'Uninstall me-shell', 'Restart me-shell', 'Indonesia', 'English', 'Bahasa / Language',
    'Untuk installer ini dan me-shell. Bisa diganti nanti di Pengaturan.', 'For this installer and me-shell. You can change it later in Settings.',
    'brightnessctl, ddcutil, NetworkManager, bluez, wl-clipboard, cliphist, cava, matugen, grim, satty,',
    'me-shell.lua, keybinds.lua, user.lua', 'me-shell.conf, keybinds.conf, user.conf',
    'VS Code', 'Python', 'Node.js', 'PHP', 'Go', 'Java', 'Docker', 'Podman', 'Database']);

// Lines that are code: no comments (except in a heredoc that calls t), no function definitions
const lines = source.split('\n').filter(line => !/^\s*#(?! \$\(t )/.test(line) && !/^\w+\(\) \{.*\}$/.test(line));
const literals = [];
for (const line of lines) {
    for (const m of line.matchAll(/(?:^|[\s;({&|])(?:t|ok|note|warn|die|step|ask|ask_no|run|must) "((?:[^"\\]|\\.)*)"/g))
        literals.push(m[1]);
    for (const m of line.matchAll(/(?:pick|menu one|menu many) "([^"$]*)" "([^"$]*)"/g))
        literals.push(m[1], m[2]);
    for (const m of line.matchAll(/^    menu one "\$.*" "(\w+)"/g))
        literals.push(m[1]);
    for (const m of line.matchAll(/menu_add \w+ "([^"]*)"(?: "([^"]*)")?/g))
        literals.push(m[1], m[2] || '');
    for (const m of line.matchAll(/(?:status|S_KEYS)="([^"]+)"/g))
        literals.push(m[1]);
    for (const m of line.matchAll(/^    \w+:\S+\) echo "([^|"]+)\|([^"]+)"/g))
        literals.push(m[1], ...(/repo resmi|grup| di |dinyalakan|ekstensi/.test(m[2]) ? [m[2]] : []));
}
const used = new Set(literals.filter(text => /[a-z]/i.test(text) && !text.includes('$')));

test('every message of the me-shell command has an English translation', () => {
    assert.equal(dump.status, 0, dump.stderr);
    assert.ok(used.size > 130, 'Only ' + used.size + ' texts found, the scan is broken');
    assert.deepEqual([...used].filter(text => !catalog.has(text) && !same.has(text)), []);
});

test('the catalog has no leftovers', () => {
    assert.deepEqual([...catalog.keys()].filter(text => !used.has(text)), []);
});

test('messages take their values through %s, so that the text can be looked up', () => {
    // Text without a letter outside of the variables is only passed along
    const mixed = literals.filter(text => /[a-z]{2}/i.test(text.replace(/\$\{[^}]*\}|\$\(.*|\$\w+/g, '')) && text.includes('$'));
    assert.deepEqual(mixed, []);
});

test('translations keep every %s', () => {
    const slots = text => (text.match(/%./g) || []).join();
    for (const [text, translation] of catalog) {
        assert.notEqual(translation, '', text);
        assert.equal(slots(translation), slots(text), text);
        assert.equal(/^ /.test(translation), /^ /.test(text), text);
    }
});

function help({ settings, env = {}, arg = 'help' } = {}) {
    const home = fs.mkdtempSync(path.join(os.tmpdir(), 'me-shell-test-'));
    try {
        if (settings !== undefined) {
            fs.mkdirSync(path.join(home, '.config/me-shell'), { recursive: true });
            fs.writeFileSync(path.join(home, '.config/me-shell/config.json'), settings);
        }
        const out = spawnSync('bash', [cli, arg], { encoding: 'utf8', env: { PATH: process.env.PATH, HOME: home, ...env } });
        assert.equal(out.status, 0, out.stderr);
        assert.equal(out.stderr, '');
        return out.stdout;
    } finally {
        fs.rmSync(home, { recursive: true });
    }
}

test('the language follows the shell setting, and the system before the first install', () => {
    assert.match(help({ env: { LANG: 'en_US.UTF-8' } }), /^Usage:/);
    assert.match(help({ env: { LANG: 'id_ID.UTF-8' } }), /^Pemakaian:/);
    assert.match(help({ settings: '{\n    "language": "en"\n}', env: { LANG: 'id_ID.UTF-8' } }), /^Usage:/);
    // A config from before this setting: the shell is in Indonesian
    assert.match(help({ settings: '{ "workspaces": 5 }', env: { LANG: 'en_US.UTF-8' } }), /^Pemakaian:/);
});

test('both help texts list the same commands', () => {
    const commands = text => text.match(/^  \S+(?=\s{3,})/gm);
    const en = commands(help({ env: { LANG: 'C' } }));
    assert.ok(en.length >= 10);
    assert.deepEqual(en, commands(help({ env: { LANG: 'id_ID.UTF-8' } })));
});
