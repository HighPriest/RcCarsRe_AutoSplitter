# RC Cars speedrun timer

Times a championship run in [RcCarsRe](https://github.com/FrankHUN88453/RcCarsRe), the rebuilt executable of RC Cars
(2003). A run starts when you create a profile or confirm "New championship", and ends when you win War Path.

There are two parts. Each one works without the other, so install either one or both:

- **Timer in the game** (the folder `rccars_speedrun`): a mod that shows the times on the screen while you play. It also has
  a planner for your route through the championship.
- **LiveSplit script** (the file `RcCarsRe.asl`): starts, splits and resets [LiveSplit](https://livesplit.org) for you.

The [Releases page](https://github.com/HighPriest/RcCarsRe_AutoSplitter/releases) has a separate download for each one:
`rccars-speedrun-mod-<version>.zip` is the timer in the game, and `RcCarsRe.asl` is the LiveSplit script.

## Which version of the game you need

| | RcCarsRe 0.4.0 | With pull request 6 | With pull requests 6 and 8 |
|---|---|---|---|
| Timer in the game | Does not start | Starts by itself | Starts by itself |
| Route planner in the game | Missing | Missing | Works |
| LiveSplit, new profile | Starts by itself | Starts by itself | Starts by itself |
| LiveSplit, "New championship" | Start it by hand when you confirm the question | Starts by itself | Starts by itself |

**No official release has these additions yet.** They are proposed to the game's author:
[pull request 6](https://github.com/FrankHUN88453/RcCarsRe/pull/6) reports new profiles and new championships, and
[pull request 8](https://github.com/FrankHUN88453/RcCarsRe/pull/8) adds menu pages for mods. Pull request 8 includes 6. Until
they are released, you have to build the game yourself, see [Development](#development).

The original `RCCARS.exe` is not supported.

## Install the timer in the game

1. Find your game folder, the one with `RcCars.exe` or `RcCarsRe.exe`. Create a folder named `mods` in it, if there is none.
2. Open `rccars-speedrun-mod-<version>.zip` and copy the folder `rccars_speedrun` from it into `mods`.
3. Start the game and open **Mods** in the main menu. `rccars_speedrun` has to be **On**. If you had to change it, press
   **Apply** and open **Mods** again.
4. Select `rccars_speedrun`, press **Settings** and set **Show timer** to **Yes**.

The same page sets the size, the side of the screen, and which of the two times the splits show. On the left side, the timer
covers the game's race messages, such as "... finished the race". On the right side it covers nothing.

To uninstall the timer, delete the folder.

## Install the LiveSplit script

1. Download `RcCarsRe.asl` and put it in a folder where it can stay.
2. Right-click LiveSplit and choose **Edit Layout...**. Press **+** and choose **Control**, then **Scriptable Auto
   Splitter**.
3. Double-click the new **Scriptable Auto Splitter** line, press **Browse...** and select `RcCarsRe.asl`. A list of events
   appears. Leave **Start**, **Split** and **Reset** ticked.
4. Untick every event that has no segment in your splits. War Path is not in the list: it is always the last split.
5. Press **OK** in both windows, then right-click LiveSplit and choose **Save Layout**.

To see the in-game time, right-click LiveSplit and choose **Compare Against**, then **Game Time**.

## During a run

- **Real time** counts everything from the start to the finish: menus, garage, loading and races that you quit.
- **In-game time** counts only driving, in every race that you finish, in any place. Races that you quit do not count.
  In LiveSplit it stands still during a race and jumps at the finish line.
- An event splits the first time you finish it, in any place and any order. For the timer, only War Path has to be won. The
  game itself opens War Path only when the profile has a win in every other event.
- Creating a profile or confirming "New championship" during a run drops that run and starts a new one.
- LiveSplit does not let a script reset a completed run. After winning War Path, reset LiveSplit yourself before the next
  attempt, or it will not start.
- You can close and reopen the game during a run. Real time goes on.

## Plan a route

The planner tells you whether your points and money are enough for every step of a route, and follows the route during a run.

Open it with the button **Route planner** on the championship screen. All mods share one place for a button there. If the
button is missing, another mod uses that place: turn that mod off under **Mods** and press **Apply**.

1. Choose one of the five routes, and under **Start** whether the run begins with a new profile or with "New championship".
   This matters for War Path, because "New championship" keeps your earlier wins.
2. Press **Add step** and choose what to do: race an event, or buy or sell a car or a part. For a race, also set the place,
   the hits and the lead in seconds that you expect. **Add step** on that page adds the next one, and **Ok** returns to the
   list.
3. Read the list. It shows your cash, points and driving time after every step. **Hits** is what you planned, and **Min.** is
   the fewest hits that the rest of the route needs from that race. The first step that is not possible is red, and the line
   below the list says why.

The route is saved after every change. The driving time is an estimate and exists only for the Road Rage.

During a run:

- The championship and garage screens show the next step. If your cash or points will no longer be enough for a later step, a
  red warning names that step, so you see it before you spend the money.
- A race shows two goals: the hits that the route needs, and the lead over the next car in seconds. A second of lead pays as
  much as a hit, so every hit lowers the lead goal by one. A goal turns green when you reach it, and a green lead is enough
  for the route.
- Your lead counts from the finish line on, until then it shows "-". It grows until the next car finishes or you leave the
  results page. That page shows the goals too, so you can see when it is time to leave.
- In the list, finished steps are gray and the next one is yellow. You can do the steps in any order. A race counts only in
  the planned place or a better one. If you change your mind, select a step and press **Done** to skip it, or change the
  route.

To hide the next step and the hits, set **Show next step** to **No** on the mod's settings page.

## Development

The files for this are in the repository, not in the downloads. [TASKS.md](TASKS.md) has the progress and
[requirements.md](requirements.md) the design.

- Run `npm install` once, then `npm test`. It needs Node.js 22 or later and no game.
- The LiveSplit script is tested with LiveSplit's own script engine. To include it, create a file named `.env` with the path
  to your LiveSplit folder, such as `LIVESPLIT_PATH=C:/LiveSplit`. This works only on Windows, and the game must be closed.
- `npm run package` builds both downloads in `dist`. It needs Windows 10 or later.
- To publish a release, commit your changes, run `npm version 0.2.0` with the new version number, then
  `git push --follow-tags`. GitHub runs the tests, builds the downloads and publishes them.
- To build a game with all additions, get the source of
  [pull request 8](https://github.com/FrankHUN88453/RcCarsRe/pull/8) and run its `build_game.bat`. For the timer alone, the
  RcCarsRe 0.4.0 source with `git apply --ignore-whitespace profile-event.patch` is enough.
