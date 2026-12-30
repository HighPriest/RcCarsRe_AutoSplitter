// Builds the downloads of a release: a zip with the game mod, and the LiveSplit script.
// Usage: node tools/build-package.mjs [output folder]

import { execFileSync } from 'node:child_process';
import { copyFileSync, mkdirSync, readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';

// Git Bash puts a tar without zip support first in the PATH.
const WINDOWS_TAR = join(process.env.SystemRoot ?? 'C:/Windows', 'System32/tar.exe');
const projectRoot = join(import.meta.dirname, '..');

const outputFolder = resolve(process.argv[2] ?? join(projectRoot, 'dist'));
const { name, version } = JSON.parse(readFileSync(join(projectRoot, 'package.json'), 'utf8'));
const modZip = join(outputFolder, `${name}-mod-${version}.zip`);
const liveSplitScript = join(outputFolder, 'RcCarsRe.asl');

mkdirSync(outputFolder, { recursive: true });
execFileSync(WINDOWS_TAR, [
  '-a', '-c', '-f', modZip,
  '-C', join(projectRoot, 'mod'), 'rccars_speedrun',
  '-C', projectRoot, 'README.md',
], { stdio: 'inherit' });
copyFileSync(join(projectRoot, 'livesplit/RcCarsRe.asl'), liveSplitScript);

console.log(modZip);
console.log(liveSplitScript);
