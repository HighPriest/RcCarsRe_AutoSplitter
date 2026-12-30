// Builds the downloads of a release and compares their content with the repository.

import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';

const projectRoot = join(import.meta.dirname, '..');
const WINDOWS_TAR = join(process.env.SystemRoot ?? '', 'System32/tar.exe');
const isWindows = process.platform === 'win32';

test('builds the mod and the LiveSplit script as separate downloads', { skip: !isWindows }, () => {
  const folder = mkdtempSync(join(tmpdir(), 'rccars-package-test-'));
  try {
    const script = join(projectRoot, 'tools/build-package.mjs');
    const downloads = join(folder, 'downloads');
    execFileSync(process.execPath, [script, downloads]);

    const { version } = JSON.parse(readText('package.json'));
    const modZip = `rccars-speedrun-mod-${version}.zip`;
    assert.deepEqual(readdirSync(downloads).sort(), ['RcCarsRe.asl', modZip]);
    assert.equal(
      readFileSync(join(downloads, 'RcCarsRe.asl'), 'utf8'), readText('livesplit/RcCarsRe.asl'),
    );

    const unpacked = join(folder, 'unpacked');
    mkdirSync(unpacked);
    execFileSync(WINDOWS_TAR, ['-x', '-f', join(downloads, modZip), '-C', unpacked]);

    assert.deepEqual(readFiles(unpacked), {
      'README.md': readText('README.md'),
      ...readFiles(join(projectRoot, 'mod')),
    });
  } finally {
    rmSync(folder, { recursive: true });
  }
});

function readText(file) {
  return readFileSync(join(projectRoot, file), 'utf8');
}

function readFiles(folder) {
  const files = readdirSync(folder, { recursive: true, withFileTypes: true })
    .filter((entry) => entry.isFile())
    .map((entry) => join(entry.parentPath, entry.name));
  return Object.fromEntries(files.map((file) => [
    file.slice(folder.length + 1).replaceAll('\\', '/'), readFileSync(file, 'utf8'),
  ]));
}
