// Runs an auto splitter script in LiveSplit's own script engine, without LiveSplit's window.
// Usage: Host.exe <LiveSplit folder> <script>
// Reads one command per line and answers each with the timer's state.

using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using LiveSplit.ASL;
using LiveSplit.Model;
using LiveSplit.Model.Comparisons;

static class Program
{
    static void Main(string[] args)
    {
        var folders = new[] { args[0], Path.Combine(args[0], "Components") };
        AppDomain.CurrentDomain.AssemblyResolve += (sender, request) =>
        {
            string fileName = new AssemblyName(request.Name).Name + ".dll";
            string path = folders
                .Select(folder => Path.Combine(folder, fileName))
                .FirstOrDefault(File.Exists);
            return path == null ? null : Assembly.LoadFrom(path);
        };
        Host.Run(File.ReadAllText(args[1]));
    }
}

static class Host
{
    static ASLScript compiledScript;
    static LiveSplitState timer;
    static ASLScript script;
    static ASLSettings settings;

    public static void Run(string scriptText)
    {
        compiledScript = ASLParser.Parse(scriptText);
        string line;
        while ((line = Console.ReadLine()) != null)
        {
            string[] words = line.Split(' ');
            try
            {
                if (words[0] == "load") Load(int.Parse(words[1]));
                else if (words[0] == "update") script.Update(timer);
                else if (words[0] == "start") new TimerModel { CurrentState = timer }.Start();
                else if (words[0] == "disable") Disable(words[1]);
                Console.WriteLine(Describe());
            }
            catch (Exception exception)
            {
                string oneLine = exception.ToString().Replace("\r", "").Replace("\n", " | ");
                Console.WriteLine("error " + oneLine);
            }
        }
    }

    static void Load(int segmentCount)
    {
        var run = new LiveSplit.Model.Run(new StandardComparisonGeneratorsFactory());
        for (int number = 1; number <= segmentCount; number++)
            run.Add(new Segment("Segment " + number));
        timer = new LiveSplitState(run, null, null, null, null);
        script = CreateFreshScript();
        settings = script.RunStartup(timer);
    }

    // Compiling takes about two seconds, so every script shares the code compiled at the start.
    static ASLScript CreateFreshScript()
    {
        const BindingFlags PRIVATE_FIELD = BindingFlags.NonPublic | BindingFlags.Instance;
        Func<string, object> readField = name =>
            typeof(ASLScript).GetField(name, PRIVATE_FIELD).GetValue(compiledScript);
        return new ASLScript(
            (ASLScript.Methods)readField("_methods"),
            (Dictionary<string, List<ASLState>>)readField("_states"));
    }

    static void Disable(string setting)
    {
        bool isBasic = settings.BasicSettings.ContainsKey(setting);
        (isBasic ? settings.BasicSettings : settings.Settings)[setting].Value = false;
    }

    static string Describe()
    {
        var splitGameTimes = timer.Run.Select(segment => FormatSeconds(segment.SplitTime.GameTime));
        return string.Join(" ", new[]
        {
            "state",
            timer.CurrentPhase.ToString(),
            timer.CurrentSplitIndex.ToString(),
            FormatSeconds(timer.CurrentTime.GameTime),
            string.Join(",", splitGameTimes),
        });
    }

    static string FormatSeconds(TimeSpan? time)
    {
        if (!time.HasValue) return "-";
        return time.Value.TotalSeconds.ToString("0.000", CultureInfo.InvariantCulture);
    }
}
