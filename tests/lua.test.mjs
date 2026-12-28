// Runs the mod's Lua tests in the same Lua version as the game.
// Every tests/*_test.lua declares its cases with test(name, run).

import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, test } from 'node:test';
import { LuaFactory } from 'wasmoon';

const projectRoot = join(import.meta.dirname, '..');

for (const testFile of listLuaFiles('tests').filter((file) => file.endsWith('_test.lua'))) {
  const cases = await loadCases(testFile);
  describe(testFile, () => {
    for (const { name, run } of cases) test(name, () => run());
  });
}

async function loadCases(testFile) {
  const lua = await createLua();
  const cases = [];
  lua.global.set('test', (name, run) => cases.push({ name, run }));
  await lua.doFile(testFile);
  return cases;
}

async function createLua() {
  const factory = new LuaFactory();
  for (const file of [...listLuaFiles('mod'), ...listLuaFiles('tests')]) {
    await factory.mountFile(file, readFileSync(join(projectRoot, file)));
  }
  return factory.createEngine();
}

function listLuaFiles(folder) {
  return readdirSync(join(projectRoot, folder), { recursive: true })
    .filter((name) => name.endsWith('.lua'))
    .map((name) => `${folder}/${name.replaceAll('\\', '/')}`);
}
