import {spawnSync} from 'node:child_process';
import {resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

const directory = fileURLToPath(new URL('.', import.meta.url));
const rules = spawnSync(process.execPath, ['--test', 'rules.test.mjs'], {
  cwd: directory, stdio: 'inherit',
});
if (rules.status !== 0) process.exit(rules.status ?? 1);
const python = resolve(directory, process.platform === 'win32'
  ? '../roeya_ai/.venv/Scripts/python.exe' : '../roeya_ai/.venv/bin/python');
const inference = spawnSync(python, ['-B', resolve(directory, '../tool/verify_emulator_visual_http.py')], {
  cwd: directory, stdio: 'inherit',
});
process.exit(inference.status ?? 1);
