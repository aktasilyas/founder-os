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

    /// <summary>Dalın ortak atadan bu yana getirdiği fark (`base...head`).</summary>
    Task<string> DiffAsync(string dir, string baseRef, string headRef, CancellationToken ct);

    /// <summary>Geçerli dala `--no-ff` birleştirme. Çakışmada birleştirme geri alınır ve hata atılır.</summary>
    Task MergeNoFfAsync(string dir, string branch, string message, CancellationToken ct);

    Task<string> CurrentBranchAsync(string dir, CancellationToken ct);

    /// <summary>İzlenmeyen dosyalar dahil hiçbir değişiklik yoksa true (yok sayılanlar sayılmaz).</summary>
    Task<bool> IsCleanAsync(string dir, CancellationToken ct);
}
