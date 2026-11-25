namespace FounderOs.Bridge.Application;

/// <summary>Bir `git` komutu başarısız oldu; ileti stderr'in ilk 500 karakteridir.</summary>
public sealed class GitException(string message) : Exception(message);

/// <summary>
/// Proje deposundaki git işlemleri. Her yöntem verilen klasörde çalışır; hata <see cref="GitException"/>.
/// Uzak depo eklenmez, hiçbir şey gönderilmez.
/// </summary>
public interface IGitClient
{
    /// <summary>`git init -b main`.</summary>
    Task InitAsync(string dir, CancellationToken ct);

    /// <summary>Bütün değişiklikleri (yeni, değişen, silinen) commit eder; değişiklik yoksa false.</summary>
    Task<bool> CommitAllAsync(string dir, string message, CancellationToken ct);

    /// <summary>`main`'den yeni dal açar ve ona geçer.</summary>
    Task CreateBranchAsync(string dir, string name, CancellationToken ct);

    Task CheckoutAsync(string dir, string name, CancellationToken ct);

    /// <summary>
    /// Dalın ortak atadan bu yana getirdiği fark (`base...head`). <paramref name="excludePath"/> doluysa o klasör farka girmez
    /// (`-- . ":(exclude)&lt;yol&gt;"`): <c>cikti/</c> belgeleri ve önceki <c>degisiklik.patch</c> sonraki turun farkına karışmaz.
    /// </summary>
    Task<string> DiffAsync(string dir, string baseRef, string headRef, string? excludePath, CancellationToken ct);

    /// <summary>Aynı farkın dosya adları (`--name-only`), <c>/</c> ayraçlı.</summary>
    Task<IReadOnlyList<string>> ChangedFilesAsync(string dir, string baseRef, string headRef, string? excludePath, CancellationToken ct);

    /// <summary>Yok sayılan dosyaları siler (`git clean -fdX`); izlenmeyen ama yok sayılmayan dosyalara dokunmaz.</summary>
    Task CleanIgnoredAsync(string dir, CancellationToken ct);

    /// <summary>
    /// <paramref name="headRef"/> dalının <paramref name="baseRef"/>'ten ayrıldığı commit'teki (ortak ata) dosyanın metni; dosya yoksa null.
    /// </summary>
    Task<string?> ReadAtMergeBaseAsync(string dir, string baseRef, string headRef, string path, CancellationToken ct);

    /// <summary>Geçerli dala `--no-ff` birleştirme. Çakışmada birleştirme geri alınır ve hata atılır.</summary>
    Task MergeNoFfAsync(string dir, string branch, string message, CancellationToken ct);

    Task<string> CurrentBranchAsync(string dir, CancellationToken ct);

    /// <summary>İzlenmeyen dosyalar dahil hiçbir değişiklik yoksa true (yok sayılanlar sayılmaz).</summary>
    Task<bool> IsCleanAsync(string dir, CancellationToken ct);
}
