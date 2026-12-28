# RC Cars speedrun timer

A speedrun timer for [RcCarsRe](https://github.com/FrankHUN88453/RcCarsRe), the rebuilt executable of RC Cars (2003).
It times a championship run from the moment a profile is created, or the career is reset, to winning the last event,
War Path. It measures real time, and in-game time, which counts only the driving in completed races.

**Status:** in development, nothing to install yet. See [TASKS.md](TASKS.md) for progress and
[requirements.md](requirements.md) for the design.

## Parts

The two parts work independently. Use either one, or both.

- **Game mod** (`mod/rccars_speedrun/`): a Lua mod that follows the run and shows a timer inside the game.
- **LiveSplit script** (`livesplit/RcCarsRe.asl`): starts, splits and resets LiveSplit by reading the game's log.

## Requirements

- A release of RcCarsRe newer than 0.3.5, with the start-of-run event and log line that were requested from its author
- For the mod: `Mods=1` and `LuaScripts=1` in `RcCarsRe.ini`, which are the defaults
- For the script: LiveSplit

With RcCarsRe 0.3.5 the script starts by itself only when a profile is created. After "New Championship", start LiveSplit
by hand when you accept the question. The script does the rest.

The original `RCCARS.exe` is not supported.

## Development

Run `npm install` once, then `npm test`. It needs Node.js 22 or later and no game.

The LiveSplit script is tested with LiveSplit's own script engine. To include it, create a file named `.env` with the path
to your LiveSplit folder, such as `LIVESPLIT_PATH=C:/LiveSplit`. This works only on Windows.
