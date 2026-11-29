using FounderOs.Bridge.Domain.Docs;

namespace FounderOs.Bridge.Domain;

public enum FileReadKind { Missing, Text, Unreadable }

/// <summary>
/// Bir commit'teki dosyanın okunuşu: yok, metin ya da okunamadı (okuma hatası, normal dosya olmayan nesne). Okunamayan dosya yok
/// sayılmaz.
/// </summary>
public sealed record FileRead(FileReadKind Kind, string? Text)
{
    public static readonly FileRead Missing = new(FileReadKind.Missing, null);
    public static readonly FileRead Unreadable = new(FileReadKind.Unreadable, null);

    public static FileRead Of(string text) => new(FileReadKind.Text, text);
}

/// <param name="VerifyRan">Köprü doğrulamayı gerçekten koştu mu.</param>
/// <param name="Review">İnceleyicinin belgesi (<c>inceleme.md</c>).</param>
/// <param name="Task">Görev tanımı (<c>gorev.md</c>).</param>
/// <param name="Architecture">Mimari belge (<c>cikti/mimari.md</c>).</param>
/// <param name="ChangedFiles">Ana dala göre değişen dosyalar.</param>
/// <param name="Pubspec">Değişiklik sonrası <c>pubspec.yaml</c>; null ise paket denetimi yapılmaz.</param>
/// <param name="BasePubspec">
/// İşin dalının ayrıldığı <c>main</c> commit'indeki <c>pubspec.yaml</c>; dosya yoksa null. <c>main</c>'e girmiş paket ya eşiği geçerek
/// ya da İlyas'ın birleştirme kararıyla girdi; yeniden sorulmaz.
/// </param>
public sealed record QualityInput(
    bool VerifyRan,
    string Review,
    string Task,
    string Architecture,
    IReadOnlyList<string> ChangedFiles,
    string? Pubspec,
    string? BasePubspec = null);

/// <summary>Kendiliğinden birleştirme eşiği. Saf: girdisini köprünün ölçtükleri ve inceleme belgesi oluşturur.</summary>
public static class QualityGate
{
    private static readonly string[] SdkPackages = ["flutter", "flutter_test", "flutter_localizations", "flutter_lints", "cupertino_icons"];

    public static QualityVerdict Evaluate(QualityInput input)
    {
        var issues = new List<string>();
        var fixable = false;

        if (!input.VerifyRan)
        {
            issues.Add("Doğrulama koşulmadı.");
        }

        var mergeable = ReviewDocuments.Mergeable(input.Review);
        if (mergeable == false)
        {
            issues.Add("İnceleyicinin hükmü: düzeltme gerekli.");
            fixable = true;
        }
        else if (mergeable is null)
        {
            issues.Add("İnceleyicinin hükmü okunamadı.");
        }

        var blocking = ReviewDocuments.BlockingFindings(input.Review);
        if (blocking > 0)
        {
            issues.Add($"Kritik ya da önemli bulgu var: {blocking}.");
            fixable = true;
        }

        var outside = OutsideScope(input.ChangedFiles, input.Task);
        if (outside.Count > 0)
        {
            var text = "Görev tanımı dışında değişen dosya: " + string.Join(", ", outside.Take(3));
            if (outside.Count > 3)
            {
                text += $" (+{outside.Count - 3} dosya)";
            }
            issues.Add(text);
            fixable = true;
        }

        if (input.Pubspec is not null)
        {
            var approved = Markdown.Backticked(Markdown.Section(input.Architecture, "Bağımlılıklar")).ToHashSet(StringComparer.Ordinal);
            var declared = Markdown.Backticked(Markdown.Section(input.Task, "Yeni bağımlılık")).ToHashSet(StringComparer.Ordinal);
            var onMain = input.BasePubspec is null ? new HashSet<string>() : Docs.Pubspec.Packages(input.BasePubspec);
            var extra = Docs.Pubspec.Packages(input.Pubspec)
                .Where(p => !SdkPackages.Contains(p) && !approved.Contains(p) && !onMain.Contains(p))
                .OrderBy(p => p, StringComparer.Ordinal)
                .ToList();
            var unapproved = extra.Where(p => !declared.Contains(p)).ToList();
            var waiting = extra.Where(declared.Contains).ToList();
            if (unapproved.Count > 0)
            {
                issues.Add($"Onaylı olmayan paket: {string.Join(", ", unapproved)}.");
                fixable = true;
            }
            if (waiting.Count > 0)
            {
                issues.Add($"Yeni paket İlyas'ın onayını bekliyor: {string.Join(", ", waiting)}.");
            }
        }

        return new QualityVerdict(issues.Count == 0, issues, fixable);
    }

    private static List<string> OutsideScope(IReadOnlyList<string> changed, string task)
    {
        var places = Markdown.Backticked(Markdown.Section(task, "Dokunulacak yerler"));
        var everywhere = places.Contains("*");
        return changed
            .Select(f => f.Replace('\\', '/'))
            .Where(f => !everywhere && f != "pubspec.lock" && !places.Any(p => p.EndsWith('/') ? f.StartsWith(p, StringComparison.Ordinal) : f == p))
            .ToList();
    }
}
