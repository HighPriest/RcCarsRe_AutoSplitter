import assert from 'node:assert/strict';
import { rmSync } from 'node:fs';
import { after, afterEach, before, describe, test } from 'node:test';
import { ScriptSession, buildPrograms } from './script-session.mjs';

const liveSplitFolder = process.env.LIVESPLIT_PATH;

const QUICK_RACE = 1, GHOST_RACE = 2, TRAINING = 4, CHAMPIONSHIP = 5, SPLIT_SCREEN = 9;
const SURF = 1, FISHERS = 2, FORT = 3, WAR_PATH = 10;

const NEW_PROFILE = 'Level: 2; players: new player Probe (C:\\RCCars\\Saves\\Players\\Probe.scp)';
const NEW_CHAMPIONSHIP =
  'Level: 2; players: new championship Probe (C:\\RCCars\\Saves\\Players\\Probe.scp)';
const PROFILE_SAVED = 'Level: 5; players: C:\\RCCars\\Saves\\Players\\Probe.scp saved';

const raceLoaded = (mode, event) =>
  `Level: 5; RACE: 6 racer(s), mode ${mode}, track ${event - 1}, difficulty 0`;
const finished = (racer, place, time) =>
  `Level: 5; RACE: racer ${racer} (Probe) finished the race: ` +
  `order ${place}, time ${time.toFixed(2)}`;
const completedRace = (mode, event, place, time) => [
  raceLoaded(mode, event),
  finished(0, place, time),
];

describe('LiveSplit script', { skip: !liveSplitFolder && 'LIVESPLIT_PATH is not set' }, () => {
  let programs, session;

  before(() => {
    programs = buildPrograms(liveSplitFolder);
    session = new ScriptSession(programs, liveSplitFolder);
  });
  afterEach(() => session.closeGame());
  after(async () => {
    await session.close();
    rmSync(programs.folder, { recursive: true, force: true, maxRetries: 5 });
  });

  async function startRun({ segments = 3 } = {}) {
    await session.load({ segments });
    await session.startGame();
    return session.log(NEW_PROFILE);
  }

  test('starts when a profile is created or New Championship is accepted', async () => {
    for (const startLine of [NEW_PROFILE, NEW_CHAMPIONSHIP]) {
      await session.load({ segments: 3 });
      await session.startGame();
      assert.equal((await session.update()).phase, 'NotRunning');
      assert.equal((await session.log(startLine)).phase, 'Running');
      await session.closeGame();
    }
  });

  test('does not start when the profile is only saved', async () => {
    await session.load({ segments: 3 });
    await session.startGame();

    assert.equal((await session.log(PROFILE_SAVED)).phase, 'NotRunning');
  });

  test('ignores lines that are older than the connection to the game', async () => {
    await session.load({ segments: 3 });
    await session.startGame({ oldLog: [NEW_PROFILE] });

    assert.equal((await session.update()).phase, 'NotRunning');
  });

  test('finds the game under its original exe name too', async () => {
    await session.load({ segments: 3 });
    await session.startGame({ exeName: 'RcCarsRe' });

    assert.equal((await session.log(NEW_PROFILE)).phase, 'Running');
  });

  test('splits events in any order and place, with the added race times', async () => {
    await startRun();
    await session.log(...completedRace(CHAMPIONSHIP, FORT, 1, 80.25));
    const state = await session.log(...completedRace(CHAMPIONSHIP, SURF, 6, 70.5));

    assert.deepEqual(state.splits, [80.25, 150.75, null]);
    assert.equal(state.phase, 'Running');
  });

  test('counts a repeated event without splitting again', async () => {
    await startRun();
    await session.log(...completedRace(CHAMPIONSHIP, SURF, 1, 80));
    await session.log(...completedRace(CHAMPIONSHIP, SURF, 1, 75));
    const state = await session.log(...completedRace(CHAMPIONSHIP, FISHERS, 1, 60));

    assert.deepEqual(state.splits, [80, 215, null]);
  });

  test('counts quick, ghost and training races, but not split screen', async () => {
    await startRun();
    for (const mode of [QUICK_RACE, GHOST_RACE, TRAINING, SPLIT_SCREEN]) {
      await session.log(...completedRace(mode, SURF, 1, 10));
    }
    const state = await session.update();

    assert.equal(state.gameTime, 30);
    assert.deepEqual(state.splits, [null, null, null]);
  });

  test('counts nothing for a race that is quit', async () => {
    await startRun();
    await session.log(raceLoaded(CHAMPIONSHIP, SURF));
    await session.log('Level: 5; RACE: pause: abort, the level is unloaded (nothing is saved)');
    const state = await session.log(...completedRace(CHAMPIONSHIP, FISHERS, 1, 60));

    assert.deepEqual(state.splits, [60, null, null]);
  });

  test('ignores opponents, chat lines and lines of mods', async () => {
    await startRun();
    const state = await session.log(
      raceLoaded(CHAMPIONSHIP, SURF),
      finished(3, 1, 55),
      'Level: 5; CHAT: >Probe finished the race',
      'Level: 0; Lua [mod]: RACE: racer 0 (Probe) finished the race: order 1, time 1.00',
    );

    assert.equal(state.gameTime, 0);
    assert.deepEqual(state.splits, [null, null, null]);
  });

  test('ends the run when War Path is won, not when it is lost', async () => {
    await startRun({ segments: 1 });

    const lost = await session.log(...completedRace(CHAMPIONSHIP, WAR_PATH, 2, 200));
    assert.equal(lost.phase, 'Running');

    const won = await session.log(...completedRace(CHAMPIONSHIP, WAR_PATH, 1, 190));
    assert.equal(won.phase, 'Ended');
    assert.deepEqual(won.splits, [390]);
  });

  test('ends the run on War Path even when segments are left', async () => {
    await startRun({ segments: 4 });
    await session.log(...completedRace(CHAMPIONSHIP, SURF, 1, 80));
    const state = await session.log(...completedRace(CHAMPIONSHIP, WAR_PATH, 1, 190));

    assert.equal(state.phase, 'Ended');
    assert.deepEqual(state.splits, [80, null, null, 270]);
  });

  test('leaves the segments alone when splitting is switched off', async () => {
    await startRun({ segments: 4 });
    await session.disable('split');
    const state = await session.log(...completedRace(CHAMPIONSHIP, WAR_PATH, 1, 190));

    assert.equal(state.phase, 'Running');
    assert.equal(state.segmentIndex, 0);
  });

  test('does not split an event that is switched off, but counts its time', async () => {
    await startRun();
    await session.disable(`event${SURF}`);
    await session.log(...completedRace(CHAMPIONSHIP, SURF, 1, 80));
    const state = await session.log(...completedRace(CHAMPIONSHIP, FISHERS, 1, 60));

    assert.deepEqual(state.splits, [140, null, null]);
  });

  test('starts again from zero when a new run begins during a run', async () => {
    await startRun();
    await session.log(...completedRace(CHAMPIONSHIP, SURF, 1, 80));
    await session.log(NEW_CHAMPIONSHIP);
    const state = await session.log(...completedRace(CHAMPIONSHIP, SURF, 1, 50));

    assert.equal(state.phase, 'Running');
    assert.deepEqual(state.splits, [50, null, null]);
  });

  test('does not split for a race that was finished before the run', async () => {
    await session.load({ segments: 3 });
    await session.startGame();
    await session.log(...completedRace(CHAMPIONSHIP, SURF, 1, 80));
    await session.log(NEW_CHAMPIONSHIP);
    const state = await session.update();

    assert.equal(state.gameTime, 0);
    assert.deepEqual(state.splits, [null, null, null]);
  });

  test('follows a run that the runner started by hand', async () => {
    await session.load({ segments: 2 });
    await session.startGame();
    await session.log(...completedRace(CHAMPIONSHIP, FISHERS, 1, 33));
    await session.startByHand();
    await session.log(...completedRace(CHAMPIONSHIP, SURF, 1, 80));
    const state = await session.log(...completedRace(CHAMPIONSHIP, WAR_PATH, 1, 190));

    assert.equal(state.phase, 'Ended');
    assert.deepEqual(state.splits, [80, 270]);
  });

  test('leaves a completed run for the runner to reset', async () => {
    await startRun({ segments: 1 });
    await session.log(...completedRace(CHAMPIONSHIP, WAR_PATH, 1, 190));
    const state = await session.log(NEW_CHAMPIONSHIP);

    assert.equal(state.phase, 'Ended');
    assert.deepEqual(state.splits, [190]);
  });

  test('continues the run after the game was closed during a race', async () => {
    await startRun();
    await session.log(...completedRace(CHAMPIONSHIP, SURF, 1, 80));
    await session.log(raceLoaded(CHAMPIONSHIP, FISHERS));
    await session.restartGame({ newLog: ['Level: 0; CREAT'] });
    const state = await session.log(...completedRace(CHAMPIONSHIP, FORT, 1, 60));

    assert.equal(state.phase, 'Running');
    assert.deepEqual(state.splits, [80, 140, null]);
  });

  test('waits for the rest of a line that is still being written', async () => {
    await startRun();
    await session.log(raceLoaded(CHAMPIONSHIP, SURF));
    const line = finished(0, 1, 80.25);

    const early = await session.logUnfinished(line.slice(0, -1));
    assert.deepEqual(early.splits, [null, null, null]);

    const state = await session.logUnfinished(line.slice(-1) + '\r\n');
    assert.deepEqual(state.splits, [80.25, null, null]);
  });
});
