const assert = require('node:assert/strict');
const { spawn } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { describe, test } = require('node:test');

const script = path.join(__dirname, '..', 'daemons/playhead.sh');

// Runs the script for `ms` against a fake busctl. `body` is bash that sets pos; t = microseconds since the start.
async function run(body, ms) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'playhead-'));
    try {
        const log = path.join(dir, 'calls');
        fs.writeFileSync(log, '');
        fs.writeFileSync(path.join(dir, 'busctl'), `#!/usr/bin/env bash
t=$(( \${EPOCHREALTIME//[!0-9]/} - START ))
echo $t >> "${log}"
${body}
echo "x $pos"
`, { mode: 0o755 });
        const child = spawn('bash', [script, 'org.test'], {
            env: { ...process.env, PATH: `${dir}:${process.env.PATH}`, START: String(Date.now() * 1000) }
        });
        let out = '';
        child.stdout.on('data', d => out += d);
        const closed = new Promise(done => child.on('close', done));
        await new Promise(done => setTimeout(done, ms));
        child.kill();
        await closed;
        const calls = fs.readFileSync(log, 'utf8').trim().split('\n').map(Number);
        return { lines: out.trim().split('\n').filter(Boolean), calls };
    } finally {
        fs.rmSync(dir, { recursive: true, force: true });
    }
}

// Together, because they mostly wait
describe('playhead.sh', { concurrency: true }, () => {
    test('a player that never reports a position is asked less and less', async () => {
        const { lines, calls } = await run('pos=0', 9000);
        assert.deepEqual(lines, []);
        const late = calls.filter(t => t > 2500000);
        assert.ok(late.length >= 1 && late.length <= 5, `${late.length} calls after the first try`);
    });

    test('whole seconds are measured at the moment they change', async () => {
        const { lines } = await run('pos=$(( t / 1000000 * 1000000 + 5000000 ))', 2500);
        assert.equal(lines[0], 'coarse 5500000');
        assert.equal(lines[1], 'exact 6000000');
        assert.equal(lines.length, 2);
    });

    test('a position that shows up late is still measured', async () => {
        const { lines } = await run('pos=$(( t < 3000000 ? 0 : t / 1000000 * 1000000 ))', 8500);
        assert.ok(lines.some(l => l.startsWith('exact ')), lines.join());
    });
});
