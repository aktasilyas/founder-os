namespace FounderOs.Bridge.Domain;

/// <summary>
/// Bir aşamanın koşu profili. <see cref="Tools"/> → <c>--tools</c>; <see cref="AllowedTools"/> → <c>--allowedTools</c>
/// (izin kuralları); <see cref="DisallowedTools"/> → <c>--disallowedTools</c> (boşsa bayrak yazılmaz).
/// <see cref="RoleFile"/> null ise aşamada ajan koşusu yoktur (köprü yapar).
/// </summary>
public sealed record StageProfile(
    string Agent,
    string? RoleFile,
    IReadOnlyList<string> Tools,
    string? OutputFile,
    string? Gate,
    TimeSpan Timeout,
    IReadOnlyList<string> AllowedTools,
    IReadOnlyList<string> DisallowedTools);

public static class StageProfiles
{
    private static readonly IReadOnlyList<string> ReadAndWeb = ["Read", "Glob", "Grep", "WebSearch", "WebFetch"];
    private static readonly IReadOnlyList<string> ReadOnly = ["Read", "Glob", "Grep"];
    private static readonly IReadOnlyList<string> DevelopTools = ["Read", "Glob", "Grep", "Edit", "Write", "Bash"];

    // Görev 1'de bu makinede doğrulanan kural yazımı (bridge/spike/K2.md).
    private static readonly IReadOnlyList<string> DevelopAllowed =
        ["Read", "Glob", "Grep", "Edit", "Write", "Bash(flutter *)", "Bash(dart *)"];
    private static readonly IReadOnlyList<string> DevelopDisallowed =
        ["Bash(flutter pub publish *)", "Bash(dart pub publish *)"];

    private static readonly TimeSpan Default = TimeSpan.FromMinutes(30);

    private static readonly StageProfile ResearchProfile =
        new("arastirmaci", "arastirmaci.md", ReadAndWeb, "cikti/arastirma.md", null, Default, ReadAndWeb, []);
    private static readonly StageProfile ScopeProfile =
        new("sef", "sef.md", ReadAndWeb, "cikti/kapsam.md", "kapsam", Default, ReadAndWeb, []);
    // Mimar dosya yazmaz; son iletisini köprü böler ve kaydeder (mimari.md, yol-haritasi.md, kararlar.md).
    private static readonly StageProfile PlanProfile =
        new("mimar", "mimar-plan.md", ReadOnly, "cikti/mimari.md", "plan", Default, ReadOnly, []);
    // Çıktı maddenin klasörüne göredir: <klasör>/gorev.md (Features.Folder).
    private static readonly StageProfile SpecProfile =
        new("mimar", "mimar-gorev.md", ReadOnly, "gorev.md", null, Default, ReadOnly, []);
    private static readonly StageProfile DevelopProfile =
        new("gelistirici", "gelistirici.md", DevelopTools, "cikti/gelistirme.md", null, TimeSpan.FromMinutes(45), DevelopAllowed, DevelopDisallowed);
    // Ajan yok: köprü proje klasöründe sabit doğrulama komutlarını koşar (Verifier).
    private static readonly StageProfile VerifyProfile =
        new("kopru", null, [], "cikti/dogrulama.md", null, Default, [], []);
    private static readonly StageProfile ReviewProfile =
        new("inceleyici", "inceleyici.md", ReadOnly, "cikti/inceleme.md", "birlestirme", Default, ReadOnly, []);
    private static readonly StageProfile MergeProfile =
        new("kopru", null, [], null, null, Default, [], []);

    public static StageProfile Of(Stage stage) => stage switch
    {
        Stage.Research => ResearchProfile,
        Stage.Scope => ScopeProfile,
        Stage.Plan => PlanProfile,
        Stage.Spec => SpecProfile,
        Stage.Develop => DevelopProfile,
        Stage.Verify => VerifyProfile,
        Stage.Review => ReviewProfile,
        Stage.Merge => MergeProfile,
        _ => throw new ArgumentOutOfRangeException(nameof(stage), stage, "Bilinmeyen aşama."),
    };
}
