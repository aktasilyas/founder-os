namespace FounderOs.Bridge.Tests.Support;

public static class Samples
{
    public static string[] Lines(string name) =>
        File.ReadAllLines(Path.Combine(AppContext.BaseDirectory, "samples", name + ".jsonl"));
}
