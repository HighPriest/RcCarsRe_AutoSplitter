// Builds the release zip: the game mod, the LiveSplit script and the README.
// Usage: node tools/build-package.mjs [output folder]

import { execFileSync } from 'node:child_process';
import { copyFileSync, cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

// Git Bash puts a tar without zip support first in the PATH.
const WINDOWS_TAR = join(process.env.SystemRoot ?? 'C:/Windows', 'System32/tar.exe');
const projectRoot = join(import.meta.dirname, '..');

const outputFolder = resolve(process.argv[2] ?? join(projectRoot, 'dist'));
const { name, version } = JSON.parse(readFileSync(join(projectRoot, 'package.json'), 'utf8'));
const zip = join(outputFolder, `${name}-${version}.zip`);

const content = mkdtempSync(join(tmpdir(), 'rccars-package-'));
try {
  cpSync(join(projectRoot, 'mod/rccars_speedrun'), join(content, 'rccars_speedrun'), {
    recursive: true,
  });
  copyFileSync(join(projectRoot, 'livesplit/RcCarsRe.asl'), join(content, 'RcCarsRe.asl'));
  copyFileSync(join(projectRoot, 'README.md'), join(content, 'README.md'));

  mkdirSync(outputFolder, { recursive: true });
  execFileSync(WINDOWS_TAR, ['-a', '-c', '-f', zip, '-C', content, '*'], { stdio: 'inherit' });
} finally {
  rmSync(content, { recursive: true });
}
console.log(zip);
