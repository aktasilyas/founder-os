namespace FounderOs.Bridge.Tests;

public sealed class WindowsFactAttribute : FactAttribute
{
    public WindowsFactAttribute(string reason)
    {
        if (!OperatingSystem.IsWindows())
        {
            Skip = $"Yalnız Windows: {reason}";
        }
    }
}
