using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Tests.Support;

public sealed class FixedClock(DateTimeOffset now) : IClock
{
    public DateTimeOffset UtcNow { get; set; } = now;

    public static FixedClock Default() => new(new DateTimeOffset(2026, 11, 25, 12, 0, 0, TimeSpan.Zero));
}
