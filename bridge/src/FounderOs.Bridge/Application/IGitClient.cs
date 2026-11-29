namespace FounderOs.Bridge.Application;

/// <summary>Bir `git` komutu başarısız oldu; ileti stderr'in ilk 500 karakteridir.</summary>
public sealed class GitException(string message) : Exception(message);

/// <summary>
/// Commit'ten önce index boş değildi (köprü dışında aşamalanmış değişiklik var); hiçbir şeye dokunulmadı. Aşamalanmış yollar
/// okunabildiyse ileti en çok <see cref="ListedPathLimit"/> tanesini sayar ve korumalı olanı (<see cref="Domain.ProtectedPaths"/>)
/// <c>(korumalı)</c> ile adlandırır; okunamadıysa ileti <see cref="DefaultMessage"/>'dır.
/// </summary>
public sealed class IndexNotOwnedException : InvalidOperationException
{
    public const string DefaultMessage = "Index köprü dışında değiştirilmiş; commit atılmadı.";
    public const int ListedPathLimit = 5;

    public IndexNotOwnedException() : base(DefaultMessage)
    {
    }

    public IndexNotOwnedException(IReadOnlyList<string> stagedPaths) : base(Describe(stagedPaths))
    {
        StagedPaths = stagedPaths;
    }

    /// <summary>Okunabildiyse aşamalanmış yollar (git'in yazdığı, <c>/</c> ayraçlı); okunamadıysa boş.</summary>
    public IReadOnlyList<string> StagedPaths { get; } = [];

    private static string Describe(IReadOnlyList<string> paths)
    {
        if (paths.Count == 0)
        {
            return DefaultMessage;
        }
        var listed = string.Join(", ", paths.Take(ListedPathLimit)
            .Select(p => Domain.ProtectedPaths.IsProtectedPath(p) ? $"{p} (korumalı)" : p));
        var rest = paths.Count - ListedPathLimit;
        return rest > 0
            ? $"{DefaultMessage} Aşamalanmış: {listed} ve {rest} dosya daha"
            : $"{DefaultMessage} Aşamalanmış: {listed}";
    }
}

/// <summary>
/// Dalın getirdiği bir değişiklik: durum harfi (<c>A</c> eklendi, <c>M</c> değişti, <c>D</c> silindi, <c>T</c> tür değişti, <c>U</c>) ve
/// git'in yazdığı yol (kırpılmaz, <c>/</c> ayraçlı). Yeniden adlandırma algılaması kapalıdır: eski yol <c>D</c>, yenisi <c>A</c>.
/// </summary>
public sealed record ChangedPath(char Status, string Path);

/// <summary>
/// Proje deposundaki git işlemleri. Her yöntem verilen klasörde çalışır; hata <see cref="GitException"/>.
/// Uzak depo eklenmez, hiçbir şey gönderilmez.
/// </summary>
public interface IGitClient
{
    /// <summary>`git init -b main`.</summary>
    Task InitAsync(string dir, CancellationToken ct);

    /// <summary>
    /// Bütün değişiklikleri (yeni, değişen, silinen) commit eder; değişiklik yoksa false. Önce index boş olmalıdır, değilse
    /// <see cref="IndexNotOwnedException"/>. Aşamalanan yollardan silinmeyen biri korumalıysa
    /// (<see cref="Domain.ProtectedPaths"/>) commit atılmaz, index olduğu gibi kalır ve
    /// <see cref="Domain.ProtectedPathStagedException"/> atılır.
    /// </summary>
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

    /// <summary>
    /// `.git/info/exclude` içindeki köprünün yönettiği bloğu (<see cref="Domain.ProtectedPaths.ExcludePatterns"/>) yazar ya da
    /// yerinde günceller; başka satırlara dokunmaz. Exclude bir kolaylıktır, sır kapısı değildir. `.git` gerçek bir klasör
    /// değilse (bağlantı ya da `gitdir:` dosyası) hiçbir şey yazmadan <see cref="GitException"/> atar.
    /// </summary>
    Task EnsureLocalExcludesAsync(string dir, CancellationToken ct);

    /// <summary>
    /// <paramref name="headRef"/> dalının <paramref name="baseRef"/>'ten ayrıldığı commit'teki (ortak ata) dosyanın metni; dosya yoksa null.
    /// </summary>
    Task<string?> ReadAtMergeBaseAsync(string dir, string baseRef, string headRef, string path, CancellationToken ct);

    /// <summary>Salt okunur: <paramref name="headRef"/> dalının <paramref name="baseRef"/>'ten ayrıldığı commit'in (ortak ata) SHA'sı.</summary>
    Task<string> MergeBaseAsync(string dir, string baseRef, string headRef, CancellationToken ct);

    /// <summary>
    /// Salt okunur: dalın ortak atadan bu yana getirdiği değişiklikler (`base...head`), yeniden adlandırma algılaması kapalı, NUL ayraçlı
    /// çıktıdan. Liste bütünüyle okunamaz ya da ayrıştırılamazsa boş liste dönmez, <see cref="GitException"/> atılır (fail-closed).
    /// </summary>
    Task<IReadOnlyList<ChangedPath>> ChangedPathsAsync(string dir, string baseRef, string headRef, CancellationToken ct);

    /// <summary>
    /// Salt okunur: <paramref name="revision"/> commit'indeki yolun metni, yalnız git nesnelerinden (çalışma klasörü okunmaz, bağ
    /// izlenmez). Yol o commit'te yoksa <see cref="Domain.FileRead.Missing"/>; normal dosya blobu değilse (klasör, bağ, alt modül)
    /// <see cref="Domain.FileRead.Unreadable"/>. Geçersiz başvuru ya da okuma hatası <see cref="GitException"/>.
    /// </summary>
    Task<Domain.FileRead> ReadFileAsync(string dir, string revision, string path, CancellationToken ct);

    /// <summary>
    /// Geçerli dala `--no-ff` birleştirme; iki ucun SHA'sı iletiye yazılır. Birleştirme sonucu commit'ten önce aynı yol
    /// denetiminden geçer. Çakışmada ya da korumalı yolda birleştirme geri alınır (`merge --abort`) ve hata atılır.
    /// </summary>
    Task MergeNoFfAsync(string dir, string branch, string message, CancellationToken ct);

    Task<string> CurrentBranchAsync(string dir, CancellationToken ct);

    /// <summary>İzlenmeyen dosyalar dahil hiçbir değişiklik yoksa true (yok sayılanlar sayılmaz).</summary>
    Task<bool> IsCleanAsync(string dir, CancellationToken ct);
}
