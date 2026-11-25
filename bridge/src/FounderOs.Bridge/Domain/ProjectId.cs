using System.Text.RegularExpressions;

namespace FounderOs.Bridge.Domain;

public static partial class ProjectId
{
    public static bool IsValid(string? value) => value is not null && Pattern().IsMatch(value);

    // \z: sondaki satır sonunu kabul etmez ($ ederdi).
    [GeneratedRegex(@"^[a-z0-9][a-z0-9-]{0,39}\z", RegexOptions.CultureInvariant)]
    private static partial Regex Pattern();
}
