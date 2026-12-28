local estimateProcessStart = dofile("mod/rccars_speedrun/scripts/lib/process_start.lua")
local expectEqual = dofile("tests/expect_equal.lua")

test("subtracts the time the process has been running", function()
  expectEqual(estimateProcessStart(1000, 40.25, nil), 959.75)
end)

test("keeps the previous estimate while the same process runs", function()
  expectEqual(estimateProcessStart(1000, 40.25, 960.7), 960.7)
end)

test("replaces the estimate of an earlier process", function()
  expectEqual(estimateProcessStart(1000, 4, 960.7), 996)
end)
