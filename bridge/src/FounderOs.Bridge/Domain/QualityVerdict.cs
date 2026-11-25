namespace FounderOs.Bridge.Domain;

/// <summary>Kalite eşiğinin hükmü: geçti mi, sorunlar neler, kendiliğinden düzeltilebilir mi. İşte JSON olarak saklanır.</summary>
public sealed record QualityVerdict(bool Passed, IReadOnlyList<string> Issues, bool Fixable);
