# Requirements

## Goal

Time a championship run in RcCarsRe, from the moment a profile is created or the career is reset with "New
Championship" to the moment the player wins the last event, War Path. Measure two times: real time, and in-game time,
which counts only the driving in completed races. Show both in the game and in LiveSplit.

## Design

Two parts that do not need each other. Each one works alone, and both follow the timing rules below.

```
game -> Lua mod -> timer inside the game
game -> game_dbg.log -> LiveSplit .asl script -> LiveSplit
```

- **The mod** uses only what the game's Lua API gives it: sandboxed scripts can follow races and menus, draw on the HUD and
  store their own settings.
- **The LiveSplit script** uses only the log that the game writes without any mod. ASL scripts are C# and can read files, so
  no bridge program is needed.
- **They share no code or files.** The rules exist twice, in Lua and in C#. That is the price of independence, so keep the
  rules few.

### Detecting the start

RcCarsRe 0.4.0, like 0.3.5, does not show both kinds of start: scripts cannot tell a confirmed screen from a cancelled one,
and an accepted "New Championship" logs only a `saved` line, like many other saves. The design needs two additions to the
game. Its source code is public since 0.4.0, so `game-patch/profile-event.patch` contains them. They are proposed to its author
in [pull request 6](https://github.com/FrankHUN88453/RcCarsRe/pull/6):

| | New profile | "New Championship" accepted |
|---|---|---|
| Lua mod | `onProfile("created", name)` (patch) | `onProfile("newchampionship", name)` (patch) |
| Game log | `players: new player <name> (<file>)` (exists) | `players: new championship <name> (<file>)` (patch) |

The names and wording are our proposal and may come out differently, so each part keeps them in one place. Until an official
release has them, test with a game built from the patched source.

The strategy planner needs more: menu pages and the profile's money, points and cars. They are Lua API 1.30, proposed in
[pull request 8](https://github.com/FrankHUN88453/RcCarsRe/pull/8), which builds on pull request 6. Without them the mod
leaves the planner out and the timer works as before.

Rejected alternatives:

- Reading the game's memory: the addresses change with every RcCarsRe release.
- Letting the parts exchange files, so that each fills the other's gaps: neither would work alone.
- Guessing the start from menu changes, or from cash and score in the profile file: both guess wrong in some cases.

### Layout

```
mod/rccars_speedrun/scripts/main.lua     connects the game's events to the modules
mod/rccars_speedrun/scripts/lib/*.lua    modules, loaded with rc.include
livesplit/RcCarsRe.asl
tests/                                   Node test runner, Lua 5.4 through wasmoon
tests/livesplit/                         runs the script in LiveSplit's own script engine
tools/                                   package script
game-patch/                              the additions that RcCarsRe needs, against its 0.4.0 source
.github/workflows/release.yml            publishes a release when a version tag is pushed
```

## Timing rules

| Moment | Rule |
|---|---|
| Start | A new profile is created, or "New Championship" resets the career |
| Split | An event is finished for the first time in the run, in any place |
| Finish | The player's car crosses the finish line of War Path in first place |
| Reset | A run starts while another one is active: the old one is dropped and the new one starts at once |

- The start is the moment the profile exists or the reset takes effect, not the opening of the screen or of a
  confirmation question.
- Losing War Path neither splits nor finishes the run. It goes on until War Path is won.
- The timer asks for no other win, but the game does: it opens War Path only when all nine other events have been won. Wins
  from before "New Championship" count, so this matters mostly for new profiles.
- Repeating any other event does not split again.
- The order of events is free. Events unlock with progress, and routes differ.
- Quick races, ghost races and training never split or finish a run, but their driving counts as in-game time.
- Split screen and network races never affect a run or its in-game time.

### The two times

| | Real time | In-game time |
|---|---|---|
| Counts | Everything from start to finish: menus, garage, loading, pauses, races that are quit | Driving, from GO until the player's car finishes, summed over all completed races of the run: championship in any place, quick races, ghost races and training |
| Does not count | Nothing is left out | Races that are quit, menus, garage, loading, the 3-2-1 countdown, pauses, and the time after the player finishes |
| Source in the mod | `os.clock`, and `os.time` across a game restart | The game's race clock (`rc.player(1).raceTime`) |
| Source in LiveSplit | LiveSplit's own timer | The time in the log's "finished the race" line |

- Lost, unpaid and repeated races count.
- This is the rule of the game's own play time on the career screen, so the two always grow by the same amount.
- The mod shows the current race's time live and takes it off again when the race is quit. The log has no running race
  clock, so in LiveSplit in-game time stands still during a race and jumps at its finish line.

### Leaderboard notes

From the [speedrun.com board](https://www.speedrun.com/rc_cars):

- The start and finish above match the Championship% rule. That rule also says "Win on every track", which the timer
  does not enforce.
- The New Game+ rules take "Race Time" from the game's own play time, which counts the same races as in-game time.
- The New Game+ rules also warn that HUD modifications may get a run rejected, so the in-game timer is off by default.
- Whether the board accepts runs on RcCarsRe at all is not known.

## Reference facts

### Championship events

From the game's `Scripts\championship.ini`, in its order. The names are the ones the speedrun.com board uses.

| No. | Level | Event | | No. | Level | Event |
|---|---|---|---|---|---|---|
| 1 | `beach_1` | Surf | | 6 | `beach_2` | Camping |
| 2 | `country_3` | Fishers | | 7 | `urban_1` | AWACS |
| 3 | `beach_3` | Fort | | 8 | `country_1` | Rancho |
| 4 | `urban_2` | AAD Base | | 9 | `country_4` | Silo |
| 5 | `country_2` | Mines | | 10 | `beach_4` | War Path |

### Money and points

The numbers are in `lib/championship.lua`, from the game's `Scripts\championship.ini`, and the rules in `lib/career.lua`.
Where each rule comes from:

- **Source:** RcCarsRe 0.4.0: `champmath.c`, `garageprice.c`, `menugarage.c`, `menuchrace.c`, `race.c` and `players.c` in
  `src/game`. They follow the original program.
- **Played:** the saves in the runner's game folder, one after each stage of a career played in the original game in 2024.
  All ten events and eight upgrades match in cash and points.
- **Tested:** scripted sessions in RcCarsRe 0.4.0.

| Rule | Source | Played | Tested |
|---|---|---|---|
| A career starts with 100 cash, 0 points and the Overkill | yes | yes | yes |
| An event opens at its points. The fee is paid when the race loads and is lost when the race is quit | yes | | yes |
| War Path also needs a **win in all nine other events** | yes | | yes |
| "New Championship" resets cash, points and cars, but keeps the best place of every event | yes | | yes |
| Places 1 to 3 pay their prize and a bonus, in cash and in points. Lower places pay nothing | yes | first place | yes |
| Bonus: 5 per hit and 5 per second ahead of the next car, together at most the third prize, also for places 2 and 3 | yes | total only | yes |
| "Hit!" and "Great hit!" pay the same | yes | | yes |
| Tires cost as much as the engine. The tire prices in the file (45 / 210 / 450) are never used | yes | yes | yes |
| Parts are bought and sold one level at a time | yes | | yes |
| Cars and parts sell for 90 %, rounded down. 0.9 is slightly too small in the game, so 50 gives 44 and not 45 | yes | | yes |
| The only car can be sold only if the money is then enough for another one | yes | | yes |
| Every car can be bought from the start | yes | | yes |

More about the bonus:

- The seconds ahead are rounded to the nearest second, when the results page is left. The clock of a car that is still
  driving goes on, so the bonus grows while the player waits there. The page opens 3 seconds after the finish line, so
  leaving it at once still pays about 15 to 20, unless the next car finishes sooner.
- Hits count until the results page is left, also after the finish line.

What counts as a hit, from the source: making another car spin or roll by ramming it, a stone or similar object above 7 km/h,
a guard above 10 km/h, and a person or a dog above 15 km/h. Objects count at most every 0.3 seconds, the others every 2.

### Lua API

From the [scripting reference](https://github.com/FrankHUN88453/RcCarsRe/blob/main/docs/modding/LUA_SCRIPTING.en.md),
API 1.28 (RcCarsRe 0.4.0). The parts that the mod uses are the same as in API 1.22 (0.3.5):

- `onMenu(name)` reports screens, including `newplayer`, `championship`, `champwin`, `race` and `results`.
- `onRaceStart(info)` runs at GO. `onRaceEnd(results)` runs when the finish script starts, so it is not the finish
  line. Use `rc.player(1).finished` or the last `onLap` for that.
- `rc.setting` / `rc.setSetting` use `Saves\Mods\<mod>.ini`. Values hold at most 1000 bytes. "Default values" on the
  settings page keeps the values that are not options.
- HUD positions are in units of 800 x 600 stretched over the picture, but text keeps its shape. A line of text is about 3.4
  times as high as a digit is wide. `rc.textWidth` includes UiScale and HudScale; no function gives the height.
- The race clock on the HUD and the results page cuts off after the hundredths; the log rounds.
- `rc.stats` is written only when a race ends or is left, on a mod reload and at exit: not suitable for a run in progress.
- `os.clock`, `os.time` and `os.date` are available. `io`, `require` and `debug` are not.
- After 5 errors the game switches the mod's scripts off.
- One call from the game may take 1,000,000 Lua instructions (`LuaBudget`).
- API 1.28 has no function that gives the profile's name, cash or points, or reports that a profile was created or reset.
- `rc.race().mode` is 0 in the menus, 1 in a quick race, 2 in a ghost race, 4 in training, 5 in the championship and 9 in
  split screen. The game adds modes 1, 2, 4 and 5 to its play time, but not 9. Network races were not checked.

API 1.30 (pull request 8) adds what the planner uses:

- `rc.registerPage`, `rc.updatePage`, `rc.openPage` and `rc.messageBox` make pages from the game's own widgets. A page has
  at most 8 items and 8 buttons, one of the items a list with at most 100 rows and 6 columns. Texts have limits too: 63
  characters for a label or a cell, 127 for a button, 255 for a text. Exceeding a limit is a Lua error.
- `rc.registerMenu` with `screen = "championship"` puts a button on the championship screen. All mods share this one place.
  The first mod gets it, and for the others the call returns `false`.
- `rc.career()` gives the profile's name, cash, points, cars with their part levels, and best places. `onCareer()` reports
  that something in it has changed, at the end of the frame.
- The entry fee is gone from `rc.career()` before the race loads. The prize arrives when the results page is left.
- `onMenu("modpage")` reports a page of any mod.

### Game log

`game_dbg.log`, next to the exe. Another program can read it while the game runs, and sees new lines within about 10 ms.
Its wording is not a documented interface and may change with a game update; 0.4.0 kept every line below. The game writes
these lines without any mod; `Lua: onMenu(...)` lines appear only when a mod is loaded, so do not use them.

| Line | Meaning |
|---|---|
| `players: new player <name> (<file>)` | A profile was created |
| `players: new championship <name> (<file>)` | Only with the patch, not in 0.4.0: "New Championship" was accepted |
| `players: <file> saved` | See below |
| `Championship: race on track 9 (Beach_4), fee 1000, entry ChampionshipEntry` | A championship race loads. Tracks count from 0 |
| `RACE: 6 racer(s), mode 5, track 9, difficulty 0` | Any race loads. The modes are those of `rc.race().mode` |
| `RACE: racer 0 (<name>) finished the race: order 1, time 7.75` | The player crossed the finish line. Order 1 is a win |
| `CAR: racer 0: Great hit! (hit 1, booster 53.0)` | The player scored a hit, "Hit!" or "Great hit!", with the count in this race |
| `Garage: upgrade page 1 answer 0x9c4` | A part was bought (`0x9c4`) or sold (`0x9c5`). Page 1 is the booster, 2 the engine, 3 the tires |
| `Garage: select car answer 0x89f` | A car was bought (`0x89f`) or sold (`0x8a0`). The line does not say which one |
| `RACE: pause: abort, the level is unloaded (nothing is saved)` | The race was quit |
| `RACE: profile: track 0 race 7.80 s, place 0, prize 65, cash 165, score 65` | The results page was left. Place counts from 0 |

A profile is saved when:

- the main menu opens after a player is selected
- a race is started from the pre-race screen, between `Championship: pre-race screen pushed` and `Championship: race on`
- a race is quit, after the abort line
- the results page is left, twice, after the `RACE: profile` line
- "New Championship" is accepted. Declining it, or leaving the pre-race screen with Back, saves nothing

### Profile file

`Saves\Players\<file>.scp`. The timer does not need it, but it helps to check results. Never write to it. With `n` as the
length of the player's name:

| Offset | Type | Value | After "New Championship" |
|---|---|---|---|
| 131275 + n | float | Play time in seconds | Kept |
| 131285 + n | int32 | Cash | 100 |
| 131295 + n | int32 | Score | 0 |

Checked with names of 1 and 5 characters. The offsets may differ for profiles with other settings. The file is a tree of
chunks: a 16-bit tag, the 32-bit position of the chunk's end, then its content. Cash has the tag `0x3025`, score `0x3026`.
`plrfile.c` in the RcCarsRe source lists the others.

### LiveSplit

From LiveSplit's source and the [auto splitter reference](https://github.com/LiveSplit/LiveSplit.AutoSplitters):

- The released LiveSplit compiles ASL scripts with the C# 5 compiler, so newer syntax such as `$"..."` and `?.` fails. Its
  newest source uses Roslyn. `System.IO`, `System.Linq` and `System.Text` are imported; write out other namespaces.
- `update` runs about 60 times a second.
- Before each action LiveSplit lists the game's modules. While the game is loading a DLL this can fail with "The handle is
  invalid", and LiveSplit skips the rest of that update. The next one works again.
- `isLoading` returning `true` pauses LiveSplit's Game Time, and `gameTime` sets it to an exact value.
- `reset` runs only while the timer is running or paused, not after the last split. `start` runs only when the timer has
  been reset, and it runs in the same update as an automatic reset.
- `state("...")` takes the process name. RcCarsRe may be installed as `RcCarsRe.exe` or renamed to `RcCars.exe` so that
  Steam starts it. Support both.
- `startup` runs once and is the only place to add settings. `init` runs each time a game process is found, `exit` when it
  ends. `update` runs before all timer actions, and returning `false` from it skips them.
- While the timer runs, the order is `isLoading`, `gameTime`, `reset`, then `split` unless `reset` returned `true`.
- To test a script, add "Scriptable Auto Splitter" to the layout. `print()` output is visible in DebugView, and script
  errors are in the Windows Application event log.
- The reference warns that reading log files is usually delayed. For this game the delay was about 10 ms.

## Global guidelines

- Rules live in plain Lua modules that do not call `rc`. What needs `rc` is tested with the stand-in game in
  `tests/fake_game.lua`.
- Never write to player saves or game files. The mod is installed by copying one folder into `mods\`.
- Do not commit game files. Facts such as event names and prices may be recorded as data.
- Do not commit personal information. Office documents carry the author's name in their properties. Keep such files in
  `.claude/`, which git ignores.
- Write scripts in UTF-8.

## Verification & Definition of Done

Before any task is marked complete:

- From Task 2 on: `npm test` passes. Set `LIVESPLIT_PATH` in `.env`, or the tests of the LiveSplit script are skipped. No
  copy of the game may run meanwhile, because the script would find it instead of the stand-in.
- After a game session with the mod, `game_dbg.log` has no `Lua [rccars_speedrun]` error or warning lines.
- The task's own "Done when" list is met. Steps that need someone to play the game are confirmed by that person, not
  assumed.

### Testing in the game without touching the real install

Copy the exe, an `RcCarsRe.ini` and a `mods` folder into an empty folder and start it from there with
`-dev -mute -novid -gamedir "<the game's folder>"`. Saves, settings and the log then stay in that folder. `-instance 2`
allows a second copy at the same time. Set `Discord=0`, `NetUPnP=0` and `NetBind=loopback` in the ini.

- The environment variable `RCCARSRE_DEVCMDS` runs console commands one after another, separated by `;`, at most 64 commands
  and 2047 characters.
- For longer tests, type into the game's developer console from a script (`AttachConsole`, `WriteConsoleInput`) and wait for
  log lines instead of fixed times. `mclick <hex id>` clicks a button by its id; the ids are in the game's source.
- Useful commands: `wait <s>`, `mclickat <x> <y>` (0 to 1), `screenshot`, `win`, `cash <n>`, `cp <n>` (move the car to a
  checkpoint), `timescale <x>`, `pause`, `lua <code>`, `quit`.
- With `Display=window` the picture is always 640 x 480. For another size, set `Display=borderless`, `Width` and `Height`,
  also in the `RcCarsRe.inst<n>.ini` that `-instance <n>` creates.
- `-dev` starts each time with a fresh copy of the profiles from `Saves\Players` in `Saves\Dev`. Mod settings stay in
  `Saves\Mods`. Profiles created in earlier sessions stay too, and the game refuses a name that exists.
- `garage` writes cash, points and the cars to the log while the garage is open. `pick <hex id> <value>` chooses a car
  (`898`) or a part's level (`9c7`). `push <km/h>` drives the car into whatever is in front of it.
- The environment variable `RCCARSRE_PARKTEST="<s> <s> <km/h>"` lets the opponents finish the first race of the session that
  many seconds after GO, and from the second time on drives the player's car into them every 6 seconds.
- To build the patched game, apply the patch to the RcCarsRe source and run its `build_game.bat`. It needs Visual Studio 2026
  or its Build Tools, whose path is written in that file.
- To click through a mod's page (API 1.30), use `mclick` with 30000 + 20 * n + i, all hexadecimal. n is 0 for the first open
  page and 1 for one on top of it. i is 1 for OK, 2 for Back, and from 4 on the items and then the buttons in their order.
  `pick <hex id> <value>` sets a choice, with values from 1. Sliders need `mclickat`. The championship screen's button is
  `77f`, and a message box answers with `8fd` or `8fe`.
- `pad <button>` presses a gamepad button and `pad -` releases it.
- The Steam release has only the English files. To check the width of other languages, put their texts in place of the
  English ones in a copy of the mod; letters that the English font lacks stay invisible.
- After `win`, the player's `place` is wrong for one frame. This does not happen on a normal finish.

## Task 1: Probe mod

A small throwaway mod in `probe/` that logs what scripts see, and a watcher that logs what other programs see. Answers
come from RcCarsRe 0.3.5, tested in developer mode as described above. In normal mode only the start up to the player
screen was checked: the log and the settings file behave the same there.

1. **Can scripts tell when a profile is created?** No. Creating, cancelling and confirming an empty name all look like
   `newplayer`, then `players`. The game log shows it.
2. **Can scripts tell when "New Championship" takes effect?** No. Accepting and declining both look like `other`, then
   `championship`. The game log has only a `saved` line, but the profile file then shows cash 100 and score 0.
3. **How does a championship race differ?** By `rc.race().mode`, which is 5. The other values are under "Lua API".
4. **What does `rc.race().track` return?** The level name with a capital letter, such as `Beach_1`. `trackIndex` is the
   event number from the table above and is the safer key.
5. **Is `place` final when `finished` becomes true?** Yes. `onRaceEnd` also runs in that same frame.
6. **Does the race clock stop during a pause?** Yes, in both kinds, to the exact value.
7. **Which races does the game's play time include?** All completed ones: championship races in any place, quick races,
   ghost races and training. Quit races and split screen are left out. Fourth place and below pay nothing, not even a
   bonus. The reward is booked when the player leaves the results page, not at the finish line.
8. **Does `os.clock()` count through loading?** Yes, within 25 ms of the system clock over a whole session.
9. **Does `rc.setSetting` work as a channel?** Yes. A write takes about 1 ms, up to 8 ms while the game starts, and another
   program sees it within about 10 ms. The value is plain text: `lastRecord=...` under `[Settings]`, sometimes with spaces
   added at the end.
10. **Can another program follow `game_dbg.log` live?** Yes.
11. **Where does HUD text show?** Everywhere except loading screens: menus, garage, races, pause and results. Scripts do not
    run while a level loads.
12. **Do the developer commands work?** Yes, see "Testing in the game".

More findings:

- Quitting a race calls `onResume` just before the race is left.
- War Path won shows `champwin`. War Path lost returns to `championship`.
- `rc.readUserFile` sees a file that another program writes while the game runs.

## Task 2: Run tracking

- Set up `package.json` with `npm test` (Node's test runner and `wasmoon`).
- A pure Lua module that receives game events with a timestamp and holds the run: phase (`idle`, `running`, `finished`),
  the current race, and the finished events in order, each with its real and in-game time.
- `main.lua` turns the game's callbacks into those events. `trackIndex` identifies the event of a championship race.
- A run starts when `onProfile` reports a created profile or a new championship.
- The run is kept in the setting `run`. `run_record.lua` describes the format.
- An active run survives a mod reload and a game restart. Real time continues while the game is closed; after a restart
  it may be off by up to a second, because only `os.time` survives. A race cut off by closing the game counts as quit.

Done when tests cover:

- start by a new profile and by "New Championship", also during an active run
- events in any order, a repeated event, an event finished in a lower place
- War Path lost, then won
- in-game time across pauses, and for lost, unpaid and repeated races, quick races, ghost races and training
- in-game time falling back after a race that is quit or cut off by closing the game
- a cancelled profile and a declined "New Championship", with and without an active run
- restoring a saved run

## Task 3: LiveSplit script

- Find the log from the game process's own path. Read only lines that arrive while LiveSplit is watching:
  an old line must not start the timer, because its real time would be wrong.
- **Start** on the two log lines under "Detecting the start". If a run is active, reset it and start again.
- **Split** at the finish line, once per event, for the track of the last championship race that was loaded.
- **Finish** with the last split when War Path ends with order 1.
- A run that the runner starts by hand is followed in the same way. This is how "New Championship" runs work in a game
  without the new log line.
- **Real time** is LiveSplit's own timer.
- **In-game time** is LiveSplit's Game Time: `isLoading` always returns true, and `gameTime` returns the new sum after each
  completed race.
- LiveSplit does not let a script reset a completed run, so the runner resets it before the next attempt. Say so in the
  install guide.
- One checkbox per event, because splits files differ: some routes have no segment for every track.
- Closing the game during a run must not reset the timer. The game starts a new log each time.

Done when, in a game release that has the new log line, with no mod installed: LiveSplit starts on both kinds of start
and not when they are cancelled, splits correctly with the events in a different order than the table above and with one
event switched off, and shows an in-game time equal to the growth of the career screen's play time, to 0.01 s per race.

## Task 4: In-game timer display and settings page

- Real time, in-game time, the current event, and the finished events with their split times, compared with the
  personal best.
- **Position:** on the left, because the menus have their buttons on the right. The screens differ in free space:
  - In a race, in the pause menu and on the last screen of the championship: both times and the events, below the racer
    list. The text shrinks where the game's own texts leave less room, and the oldest events drop out when they do not fit.
    On the left it covers the game's race messages, which use x 20 to 420 and y 260 to 430. Scripts cannot move them.
  - Everywhere else: only the two times, in one line right of the page title.
  - In split screen: nothing.
- **Personal best:** the splits of the best finished run, separately for each of the two times. An event is compared with
  the same event of that run, also when the order differs.
- A finished run becomes the personal best only when the next run starts, as in LiveSplit. Until then it stays compared with
  the run that it beat.
- Store the personal best with `rc.setSetting`. `rc.stats` would be written only after the next race, so a crash before that
  would lose it, because the finished run is already replaced.
- Settings page: timer on or off (default off), which time the splits show, side of the screen (default left), size.
- Texts in English, Hungarian, Russian and Polish, the four languages the game's mods support.

Done when, in a game release that has `onProfile`: the display is readable on every screen where the game draws it,
stays clear of the game's own HUD, works without LiveSplit, and matches LiveSplit's real time within 0.1 s when both run.

## Task 5: Full run and release

- Run one full championship from a new profile to War Path in the sandbox, driven by a script, with both parts running.
  Compare them with each other, and in-game time with the game's own play time. A run played by hand is Task 11.
- Check both parts in a game with the two additions: accept and decline "New Championship", and create and cancel a profile.
- Install guide in `README.md` for both parts, each usable on its own, including how to add the script
  in LiveSplit's layout editor.
- A script that builds the downloads: `npm run package`. The mod and the LiveSplit script are separate, because each one is
  used without the other: a zip with the mod folder and the README, and the plain `.asl` file.
- Do not give the mod a version in a `mod.ini`. In network races the game refuses players whose mod versions differ.
- A GitHub action that tests the project, builds the downloads and publishes them as a release when a tag starting with
  `v` is pushed. It fails when the tag differs from the version in `package.json`. It downloads a fixed LiveSplit
  release, so that the script's tests are not skipped.

Done when: someone can install from the downloads using only the README, and the full run splits without manual help.

## Extension: strategy tracking

Starts after Task 5. The runner plans a route: which events to do, with which expected result, and which cars to buy or
sell and what to upgrade in between. The planner says whether points and money are enough for every step.

### Existing planner

`RCCarsPlanner_f77ac16f.xlsx` is the runner's earlier planner, with two complete routes for the Overkill. It is not in the
repository; the runner keeps it in `.claude/`. Its rules are the starting point for Tasks 6 and 7:

- **Points** ("score") only grow: win prize + hit bonus. An event unlocks when points reach its `AccessCash`.
- **Money** changes by prize + hit bonus - entry fee, and falls with every purchase.
- **Hit bonus:** 5 per hit, up to a limit for each event. That limit equals the third-place prize.
- **Time estimate:** a base time per event, a gain per remaining race for each upgrade, and 0.25 s per hit.

Compared with the game (see "Money and points"):

- Every number in the workbook is right, including its tire prices of 65 / 290 / 730.
- Winning the nine other events gives 4500 points, and War Path needs 5000. At least 500 more must come from bonuses (at
  most 1315 in those nine wins) or from repeated events.

What the workbook does not cover: the bonus for the lead, the wins that War Path needs, buying and selling cars, the other
two cars, places below first, repeated events, and a warning when money is short for an upgrade.

`Scripts\championship.ini` is inside `RCCars.pack` in the Steam release. Upstream's `tools/rccars_track_editor/gamefs.py` can
read it.

### Task 6: Economy rules

- Confirm the workbook's rules in the game: points per "Hit!" and per "Great hit!", how the gap bonus rounds, and the tire
  prices.
- Find out what the workbook leaves out: bonuses for second and third place, how cars are unlocked, what selling a car or
  downgrading returns, and what happens when the player cannot pay an entry fee.
- Record prices and rules in a data file, with the source of each.

The answers are under "Money and points".

Done when: the rules reproduce the cash and points of at least one real career, race by race.

### Task 7: Strategy calculator

- A pure module on top of `lib/career.lua`: takes a list of steps (race an event with an expected place and number of hits,
  buy, sell, upgrade) and returns money, points and estimated time after each one, and the first step that is not possible
  with the reason.
- For each event, also give the hits needed to afford the next steps.
- Ask whether the profile has earlier wins, because they decide whether War Path needs all nine events in this route.

How it came out:

- `lib/strategy.lua` has `strategy.evaluate(career, steps, estimates)`. The career it starts from holds the cash, points,
  cars and earlier wins, so a route can also start in the middle of a championship. It stays unchanged.
- `fewestHits` of a race is the fewest hits with which the route gets as far as it can when the other races go as planned.
  It covers all later steps, for points as well as money.
- A race pays for a limited number of hits, so hits above `mostPaidHits` never help.
- `lib/time_estimates.lua` has the workbook's times. They exist only for the Overkill: after a race with another car the
  time is unknown. They are the runner's estimates, not measurements.
- A route of 100 steps needs a large part of the instructions that the game allows for one call, so evaluate once for each
  change of the route, not in every frame.

Done when: tests cover both routes of the workbook with the same results, too little money for an event and for an
upgrade, too few points, a missing win for War Path, a car change, and a race that is not won.

### Task 8: Strategy interface

- Edit a route, save it, and see at once which step fails.
- During a run, show the next step, the hits and the lead still needed in the current race, and actual money and points
  against the plan.
- It lives in the game. The mod creates its menu pages.

How it came out:

- **Where:** a button on the championship screen opens the page "Route planner" with the steps. A second page edits one step.
  There are five routes with up to 100 steps each, kept in the mod's settings. The main menu has no button for it, because
  all mods share two places there. If another mod has the place on the championship screen, the planner cannot be opened
  and the mod writes a warning to the game log.
- **Start:** a route starts from a new profile or from "New championship", which keeps the wins of the current profile.
- **Hits:** the column "Hits" has the planned hits and "Min." the fewest that the rest of the route needs.
- **Following:** the run follows the chosen route from the same moment as the timer, on the profile of the run only, also
  after a restart of the game. It ends when War Path is won.
- **Done steps:** a step is done when the player has done the same thing, in any order. A race counts when the results page
  is left, and only in the planned place or a better one. The player can also mark a step as done, or take that back.
- **After a surprise:** the open steps are checked again from the real cash, points and cars, so a worse result shows up
  before the money is spent. During a race the fee counts as not paid yet, because the race is still an open step.
- **Display:** the next step and the first impossible one in a line on the championship and garage screens, and the goals
  "Hits 5 / 8" and "Lead 2 / 3" beside the race and on the results page. It has its own option and works without the timer.
- **Goals of a race:** the hits goal expects the planned lead. The lead goal expects no more hits than the player has so
  far, so reaching it is always enough. Both expect the planned place.
- **Lead:** the race time of the next car minus the player's, rounded like the game's "Gap bonus". Both clocks run until the
  player finishes, so there is no lead before that. The game's racer list shows its own estimate, which scripts cannot read.
- **Names:** the planner uses the garage's names of the cars: Road Rage, Tornado Buggy and Warhammer. The Overkill of the
  game file is the Road Rage.
- **Instructions:** changing a route of 100 steps takes about 180,000 Lua instructions.
- Texts in Hungarian, Russian and Polish have not been checked by native speakers.
- RcCarsRe 0.4.0 (API 1.28) has neither menu pages for mods nor a way to read cash, points, cars and places. API 1.30 adds
  both. It is proposed to the author of RcCarsRe. As with the start event, there is no workaround for a game without it.
- Saving needs nothing new: a route of 20 to 40 steps fits in `rc.setSetting` when it is split over several values.

Done when: a planned route can be followed through a real run, and a worse result than planned is shown before the
runner spends money on it.

## Extension: results history and delta timer

Starts after Task 5 and does not need the strategy extension. The mod remembers every result and shows during a race, at
each checkpoint, how much time the player has gained or lost against the best result.

### What to take from LiveSplit

[LiveSplit](https://github.com/LiveSplit/LiveSplit) solves the same problem for whole runs. Its model is in
`src/LiveSplit.Core/Model`:

- **Attempts and best times are separate** (`Attempt.cs`, `SegmentHistory.cs`). Every attempt is stored with its date and
  its times, also when it was not a record.
- **The comparison changes only after a better final time** (`UpdatePBSplits` in `TimerModel.cs`), never in the middle of
  an attempt.
- **Delta** = current time - time of the comparison at the same point. The last delta stays visible until the next one.
- **A live delta appears only once the player is behind** (`CheckLiveDelta` in `LiveSplitStateHelper.cs`): when the clock
  passes the comparison's time for the next point, the loss counts up without waiting for that point.
- **Four colours** (`GetSplitColor`): ahead or behind, each either gaining or losing since the previous point.

### Task 9: Results history

- **Completed race:** date, track, number of laps, mode, place, race time, and the race clock each time the player passes a
  checkpoint. Races that are quit are not stored.
- **Run:** date, both times and the splits. Store it when it is finished, and also when a new run replaces it.
- **Best result** of a race = the lowest race time with the same track and number of laps, in any mode and place. Lap
  counts differ: the championship has 5 laps, a quick race may have 3.
- Find out whether scripts can read the player's car and its upgrades. If they can, store them with the result.
- Store everything with `rc.stats`. It is written when a race ends or is left, which suits results. It holds 1000 keys of
  1000 bytes. The longest race seen so far has 5 laps with 5 checkpoints, about 210 bytes.
- Keep the newest 500 races and 100 runs, and never remove a best result.
- Take over the personal best that Task 4 stored.
- Show the best and the latest results of each event outside races. Decide first where: on a page of its
  own, opened from the main menu with `rc.registerMenu`, or as a part of the timer display.

Done when: tests cover a first result, a better and a worse one, a quit race, different lap counts, and the limits; and
the history is still there after a game restart.

### Task 10: Delta timer

- `onCheckpoint(car, index)` reports the checkpoints. Compare by the count of passed checkpoints, because each lap passes
  the same ones again. Check whether the race clock is exact at that moment or one frame late.
- Show the delta on the in-game timer, for example `-0.42` for a gain and `+1.08` for a loss, following the rules above
  for the comparison, the live delta and the colours.
- At the finish line, show the difference to the best result and whether it is a new best.
- Without a best result for this track and number of laps, show the checkpoint times only.
- Settings page: delta on or off.

Not included: LiveSplit's "best segments", a comparison made of the best time for each part. The stored checkpoint times
allow adding it later.

Done when: tests cover gaining, losing, falling behind between two checkpoints, a new best, and a race without a best
result; and in the real game the delta at the finish line equals the difference between the two race times.

## Task 11: Full run played by hand

Deferred by the runner on 2026-12-30.

- Play one full championship from a new profile to War Path with both parts running, and compare them with a video or a
  manual timer. Compare in-game time with the race time on the game's career screen.

Done when: the full run splits without manual help, and every difference is explained.

## Out of scope for now

- Listing the script in LiveSplit's built-in auto splitter list. That takes a pull request to its
  [reference repository](https://github.com/LiveSplit/LiveSplit.AutoSplitters).
- The original `RCCARS.exe`.
