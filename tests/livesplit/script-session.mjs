// Connects the auto splitter, running in LiveSplit's own engine, to a stand-in for the game.

import { execFileSync, spawn } from 'node:child_process';
import { once } from 'node:events';
import { appendFileSync, copyFileSync, mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createInterface } from 'node:readline';

const COMPILER = 'C:/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe';
const SCRIPT = join(import.meta.dirname, '../../livesplit/RcCarsRe.asl');

export function buildPrograms(liveSplitFolder) {
  const folder = mkdtempSync(join(tmpdir(), 'rccars-autosplitter-'));
  const programs = { folder, host: join(folder, 'Host.exe'), game: join(folder, 'FakeGame.exe') };
  compile('Host.cs', programs.host, [
    join(liveSplitFolder, 'LiveSplit.Core.dll'),
    join(liveSplitFolder, 'Components/LiveSplit.ScriptableAutoSplit.dll'),
  ]);
  compile('FakeGame.cs', programs.game, []);
  return programs;
}

function compile(source, output, references) {
  const options = ['/nologo', `/out:${output}`, ...references.map((path) => `/r:${path}`)];
  execFileSync(COMPILER, [...options, join(import.meta.dirname, source)]);
}

export class ScriptSession {
  #host;
  #answers;
  #gameProcess;
  #logPath;

  constructor(programs, liveSplitFolder) {
    this.programs = programs;
    // The script engine looks for LiveSplit's DLLs in the current folder.
    this.#host = spawn(programs.host, [liveSplitFolder, SCRIPT], {
      cwd: liveSplitFolder,
      stdio: ['pipe', 'pipe', 'inherit'],
    });
    this.#answers = createInterface({ input: this.#host.stdout })[Symbol.asyncIterator]();
  }

  async load({ segments }) {
    await this.#ask(`load ${segments}`);
  }

  async disable(setting) {
    await this.#ask(`disable ${setting}`);
  }

  async startGame({ exeName = 'RcCars', oldLog = [] } = {}) {
    const gameFolder = mkdtempSync(join(this.programs.folder, 'game-'));
    const exe = join(gameFolder, `${exeName}.exe`);
    copyFileSync(this.programs.game, exe);
    this.#logPath = join(gameFolder, 'game_dbg.log');
    writeFileSync(this.#logPath, toLogText(oldLog));
    await this.#runGame(exe);
  }

  async restartGame({ newLog }) {
    const exe = this.#gameProcess.spawnfile;
    await this.closeGame();
    await this.update();
    await this.#runGame(exe);
    writeFileSync(this.#logPath, toLogText(newLog));
    return this.update();
  }

  async #runGame(exe) {
    this.#gameProcess = spawn(exe);
    // Listing the modules of a process fails while it is still loading them.
    await once(this.#gameProcess.stdout, 'data');
    await this.update();
  }

  async closeGame() {
    if (!this.#gameProcess?.kill()) return;
    await once(this.#gameProcess, 'exit');
  }

  async log(...lines) {
    appendFileSync(this.#logPath, toLogText(lines));
    return this.update();
  }

  async logUnfinished(text) {
    appendFileSync(this.#logPath, text);
    return this.update();
  }

  startByHand() {
    return this.#ask('start');
  }

  update() {
    return this.#ask('update');
  }

  async #ask(command) {
    this.#host.stdin.write(command + '\n');
    const { value } = await this.#answers.next();
    if (!value?.startsWith('state ')) throw new Error(`"${command}" failed: ${value}`);
    const [, phase, segmentIndex, gameTime, splits] = value.split(' ');
    return {
      phase,
      segmentIndex: Number(segmentIndex),
      gameTime: Number(gameTime),
      splits: splits.split(',').map((time) => (time === '-' ? null : Number(time))),
    };
  }

  async close() {
    await this.closeGame();
    this.#host.stdin.end();
    await once(this.#host, 'exit');
  }
}

function toLogText(lines) {
  return lines.map((line) => `${line}\r\n`).join('');
}
