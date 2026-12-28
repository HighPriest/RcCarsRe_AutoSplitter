// LiveSplit auto splitter for a championship run in RcCarsRe, the rebuilt RC Cars (2003).
// It follows the log that the game writes next to its exe, so it needs no mod.
// LiveSplit compiles scripts as C# 5.

state("RcCars") {}
state("RcCarsRe") {}

startup
{
    vars.WAR_PATH = 10;
    var eventNames = new[]
    {
        "Surf", "Fishers", "Fort", "AAD Base", "Mines", "Camping", "AWACS", "Rancho", "Silo"
    };
    settings.Add("events", true, "Split when an event is finished for the first time");
    for (int index = 0; index < eventNames.Length; index++)
        settings.Add("event" + (index + 1), true, eventNames[index], "events");

    vars.runStarted = new System.Text.RegularExpressions.Regex(
        @"^Level: \d+; players: new (player|championship) ");
    vars.raceLoaded = new System.Text.RegularExpressions.Regex(
        @"^Level: \d+; RACE: \d+ racer\(s\), mode (\d+), track (\d+),");
    vars.playerFinished = new System.Text.RegularExpressions.Regex(
        @"^Level: \d+; RACE: racer 0 \(.*\) finished the race: order (\d+), time (\d+\.\d+)");

    vars.timerModel = new TimerModel { CurrentState = timer };
    vars.inGameTime = TimeSpan.Zero;
    vars.finishedEvent = 0;
    vars.splitEvents = new HashSet<int>();

    vars.readNewLines = (Func<string[]>)(() =>
    {
        using (var log = new FileStream(vars.logPath, FileMode.Open, FileAccess.Read,
            FileShare.ReadWrite | FileShare.Delete))
        using (var reader = new StreamReader(log, Encoding.ASCII))
        {
            bool isNewLog = log.Length < vars.logPosition;
            if (isNewLog)
            {
                vars.logPosition = 0L;
                vars.unfinishedLine = "";
            }

            log.Position = vars.logPosition;
            string text = vars.unfinishedLine + reader.ReadToEnd();
            vars.logPosition = log.Position;

            string[] lines = text.Split('\n');
            vars.unfinishedLine = lines[lines.Length - 1];
            return lines.Take(lines.Length - 1).ToArray();
        }
    });
}

init
{
    vars.logPath = Path.Combine(
        Path.GetDirectoryName(modules.First().FileName), "game_dbg.log");
    vars.logPosition = File.Exists(vars.logPath) ? new FileInfo(vars.logPath).Length : 0L;
    vars.unfinishedLine = "";
    vars.raceMode = 0;
    vars.raceEvent = 0;
}

update
{
    const int CHAMPIONSHIP = 5;
    // Quick races, ghost races, training and the championship: the game's play time has no others.
    var countedModes = new[] { 1, 2, 4, CHAMPIONSHIP };

    vars.hasRunStarted = false;
    foreach (string line in vars.readNewLines())
    {
        if (vars.runStarted.IsMatch(line)) vars.hasRunStarted = true;

        var raceLoaded = vars.raceLoaded.Match(line);
        if (raceLoaded.Success)
        {
            vars.raceMode = int.Parse(raceLoaded.Groups[1].Value);
            vars.raceEvent = int.Parse(raceLoaded.Groups[2].Value) + 1;
        }

        var finish = vars.playerFinished.Match(line);
        if (finish.Success && countedModes.Contains((int)vars.raceMode))
        {
            vars.inGameTime += TimeSpan.FromSeconds(double.Parse(
                finish.Groups[2].Value, System.Globalization.CultureInfo.InvariantCulture));

            bool isWon = finish.Groups[1].Value == "1";
            if (vars.raceMode == CHAMPIONSHIP && (isWon || vars.raceEvent != vars.WAR_PATH))
                vars.finishedEvent = vars.raceEvent;
        }
    }
}

start
{
    return vars.hasRunStarted;
}

onStart
{
    vars.inGameTime = TimeSpan.Zero;
    vars.finishedEvent = 0;
    vars.splitEvents.Clear();
}

reset
{
    return vars.hasRunStarted;
}

split
{
    // The event waits for this action, because LiveSplit can skip one while the game loads a DLL.
    int finishedEvent = vars.finishedEvent;
    vars.finishedEvent = 0;

    if (finishedEvent == 0 || !vars.splitEvents.Add(finishedEvent)) return false;
    if (finishedEvent != vars.WAR_PATH) return settings["event" + finishedEvent];

    // Winning War Path ends the run, also when the splits file has segments that were not reached.
    while (settings.SplitEnabled && timer.CurrentSplitIndex < timer.Run.Count - 1)
        vars.timerModel.SkipSplit();
    return true;
}

isLoading
{
    return true;
}

gameTime
{
    return vars.inGameTime;
}
