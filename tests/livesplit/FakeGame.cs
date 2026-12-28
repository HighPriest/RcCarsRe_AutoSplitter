// Stands in for the game's process, which LiveSplit finds by its name. Runs until it is killed.

static class FakeGame
{
    static void Main()
    {
        System.Console.WriteLine("loaded");
        System.Threading.Thread.Sleep(System.Threading.Timeout.Infinite);
    }
}
