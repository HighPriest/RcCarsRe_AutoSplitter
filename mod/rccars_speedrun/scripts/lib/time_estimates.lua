-- How long the events take, in seconds, from the runner's old planner. It knows only the Overkill.

return {
  secondsPerHit = 0.25,
  cars = {
    overkill = {
      -- By event number, without parts.
      eventTimes = {273, 293, 272, 340, 363, 269, 246, 347, 279, 336},
      -- What each level saves in every race.
      partGains = {booster = {5, 2, 2}, engine = {5, 10, 15}, tires = {3, 5, 8}},
    },
  },
}
