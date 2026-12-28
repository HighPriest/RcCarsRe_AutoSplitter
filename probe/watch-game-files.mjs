// Records when the game's files change, as another program sees it.
// Usage: node watch-game-files.mjs <folder of the game's exe> <output file>
import { appendFileSync, closeSync, existsSync, openSync, readFileSync, readSync, readdirSync, statSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { join } from 'node:path';

const POLL_MILLISECONDS = 10;
const WATCHED_EXTENSIONS = ['.scp', '.bak', '.ini'];
const LOG_NAME = /^game_dbg.*\.log$/;
const LOG_PATTERN = /Lua|players:|saves:|profile:|finished the race|Championship|GO -|dev|menutest|garage/i;

const [gameFolder, outputFile] = process.argv.slice(2);
const savesFolder = join(gameFolder, 'Saves');

const knownHashes = new Map();
const knownTimes = new Map();
let logPosition = 0;
let unfinishedLine = '';

setInterval(() => {
  attempt('log', readNewLogLines);
  attempt('saves', reportChangedSaves);
}, POLL_MILLISECONDS);

function attempt(name, action) {
  try {
    action();
  } catch (error) {
    report('ERROR', `${name}: ${error.message}`);
  }
}

function readNewLogLines() {
  const logName = readdirSync(gameFolder).find(name => LOG_NAME.test(name));
  if (!logName) return;

  const logFile = join(gameFolder, logName);
  const size = statSync(logFile).size;
  if (size < logPosition) logPosition = 0;
  if (size === logPosition) return;

  const chunk = Buffer.alloc(size - logPosition);
  const handle = openSync(logFile, 'r');
  readSync(handle, chunk, 0, chunk.length, logPosition);
  closeSync(handle);
  logPosition = size;

  const lines = (unfinishedLine + chunk.toString('latin1')).split(/\r?\n/);
  unfinishedLine = lines.pop();
  lines.filter(line => LOG_PATTERN.test(line)).forEach(line => report('LOG', line));
}

function reportChangedSaves() {
  if (!existsSync(savesFolder)) return;
  for (const entry of readdirSync(savesFolder, { recursive: true })) {
    if (!WATCHED_EXTENSIONS.some(extension => entry.toLowerCase().endsWith(extension))) continue;

    const file = join(savesFolder, entry);
    const modified = statSync(file).mtimeMs;
    if (knownTimes.get(entry) === modified) continue;
    knownTimes.set(entry, modified);

    const content = readFileSync(file);
    const hash = createHash('sha1').update(content).digest('hex').slice(0, 8);
    const sameContent = knownHashes.get(entry) === hash ? ' (same content)' : '';
    knownHashes.set(entry, hash);
    const text = entry.endsWith('.ini') ? ` ${content.toString('utf8').replace(/\r?\n/g, ' / ')}` : '';
    report('FILE', `${entry} ${content.length} bytes ${hash}${sameContent}${text}`);
  }
}

function report(kind, text) {
  appendFileSync(outputFile, `${(Date.now() / 1000).toFixed(3)} ${kind} ${text}\n`);
}
