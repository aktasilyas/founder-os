using System.Diagnostics;
using System.Text;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Infrastructure;

/// <summary>
/// Makinedeki `git` ile <see cref="IGitClient"/>. Kabuk yok (`ArgumentList`), çıktı UTF-8, `core.quotepath=false`.
/// Satır sonları dönüştürülmez (`core.autocrlf=false`): dosya diskte nasılsa depoya öyle girer, `IsCleanAsync` ve fark
/// makinenin genel `autocrlf` ayarından etkilenmez. Düzenleyici, sayfalayıcı ve parola istemi açılmaz. Depo hook'ları
/// (`core.hooksPath`) ve kimlik bilgisi yardımcısı (`credential.helper`) kapalıdır. Depo kaynaklı üç çalıştırma yolu da
/// kapalıdır: `core.fsmonitor` betiği ve yerleşik daemon (`core.fsmonitor=false`), commit sonrası ayrılmış arka plan bakımı
/// (`maintenance.auto=false`) ve içerik farkında `textconv` (`--no-textconv`). Sınır: bunlar yolları daraltır, kapatmaz.
/// Ajan aynı kullanıcıyla `.git/config` ve `.git/info/attributes` yazabildiği sürece depo ayarındaki süzgeç
/// (`filter.*.clean`/`smudge`) ve birleştirme sürücüsü (`merge.*.driver`) köprünün işlemlerinde çalışır; gerçek çözüm
/// gitdir'in ajanın yazamayacağı yerde durmasıdır (F0-2b). Her `git` süreci bir Job Object'e eklenir;
/// eklenemezse süreç durdurulur ve <see cref="ProcessContainmentException"/> atılır. Köprü proje klasöründe dosya silmez
/// (yok sayılan dosyaları temizleme yoktur); commit ve birleştirme aşamalanan yolları <see cref="ProtectedPaths"/> ile denetler.
/// Commit, dal değiştirme ve birleştirme, dokunacağı yollarda bağ varsa başlamaz (<see cref="WorkTreeLinks"/>). Commit yalnız
/// taranmış yolları ekler ve ekleme sırasında değişen dosya varsa atılmaz.
/// </summary>
public sealed class GitCliClient : IGitClient, IDisposable
{
    public const string BridgeName = "Founder OS";
    public const string BridgeEmail = "kopru@founder-os.local";

    /// <summary>Köprünün commit'leri makinenin `user.name`/`user.email` ayarından bağımsız olarak hep bu kimlikle atılır.</summary>
    private static readonly string[] Identity = ["-c", "user.name=" + BridgeName, "-c", "user.email=" + BridgeEmail];
    private const int MaxErrorLength = 500;
    private static readonly UTF8Encoding Utf8NoBom = new(encoderShouldEmitUTF8Identifier: false);

    private static readonly string[] FixedConfig =
    [
        "-c", "core.quotepath=false",
        "-c", "core.autocrlf=false",
        "-c", "core.safecrlf=false",
        "-c", "core.pager=",
        "-c", "commit.gpgsign=false",
        "-c", "i18n.commitEncoding=utf-8",
        "-c", "i18n.logOutputEncoding=utf-8",
        "-c", "core.hooksPath=" + (OperatingSystem.IsWindows() ? "NUL" : "/dev/null"),
        "-c", "credential.helper=",
        "-c", "core.fsmonitor=false",
        "-c", "maintenance.auto=false",
    ];

    private readonly IReadOnlyDictionary<string, string>? _environment;
    private readonly IProcessJob _job;
    private readonly ChildProcessJob? _ownedJob;
    private readonly bool _explicitJob;

    /// <summary>`--name-status` durum harfleri (`--no-renames` ile R ve C gelmez); başka harf ayrıştırma hatasıdır.</summary>
    private const string KnownStatuses = "ADMTU";
    private const string UnreadableStagedMessage = "Aşamalı değişiklik listesi okunamadı; commit atılmadı.";
    private const string ChangedDuringCommitMessage = "Dosyalar commit sırasında değişti; commit atılmadı: ";
    private const string UnreadableChangedMessage = "Değişen dosya listesi okunamadı.";
    private const string UnreadableTreeMessage = "Commit'teki dosya listesi okunamadı.";

    /// <summary>Tek `add` çağrısındaki yol metninin üst sınırı (Windows komut satırı 32.767 karakterdir).</summary>
    internal const int AddPathCharacters = 8000;

    /// <summary>Normal dosya blobunun kipleri; bağ (<c>120000</c>), alt modül (<c>160000</c>) ve klasör (<c>040000</c>) değildir.</summary>
    private static readonly string[] RegularFileModes = ["100644", "100755"];

    public GitCliClient(IReadOnlyDictionary<string, string>? environment = null)
    {
        _environment = environment;
        _ownedJob = new ChildProcessJob();
        _job = _ownedJob;
        Exec = ExecProcessAsync;
    }

    /// <summary>Testler için: süreçler verilen işe eklenir, köprünün kendi kapsaması aranmaz.</summary>
    internal GitCliClient(IProcessJob job, IReadOnlyDictionary<string, string>? environment = null)
    {
        _environment = environment;
        _job = job;
        _explicitJob = true;
        Exec = ExecProcessAsync;
    }

    /// <summary>
    /// Bir `git` komutunu koşar: (klasör, argümanlar) → (çıkış kodu, stdout, stderr). Testler sahte çıktı için değiştirir;
    /// varsayılanı gerçek süreçtir.
    /// </summary>
    internal Func<string, string[], CancellationToken, Task<(int Exit, string Stdout, string Stderr)>> Exec { get; set; }

    public void Dispose() => _ownedJob?.Dispose();

    public Task InitAsync(string dir, CancellationToken ct)
    {
        Directory.CreateDirectory(dir);
        return RunAsync(dir, ["init", "-q", "-b", "main"], ct);
    }

    public async Task<bool> CommitAllAsync(string dir, string message, CancellationToken ct)
    {
        // Önkoşul: index köprünündür. Köprü dışında aşamalanmış bir şey varsa hiçbir şeye dokunulmaz.
        if (!await IndexIsEmptyAsync(dir, ct))
        {
            throw await IndexNotOwnedAsync(dir, ct);
        }
        var tracked = await TrackedChangesAsync(dir, ct);
        var untracked = await ListFilesAsync(dir, ["--others", "--exclude-standard"], ct);
        List<string> listed = [.. tracked, .. untracked];
        await ThrowIfLinkedAsync(dir, null, ct, listed);
        if (listed.Count == 0)
        {
            return false;
        }
        // İzlenenler `-u` ile eklenir: `-A`, yok sayılan klasördeki izlenen dosyada düşer ve dosyanın yerine gelen klasörü tümüyle alır.
        await AddAsync(dir, "-u", tracked, ct);
        await AddAsync(dir, "-A", untracked, ct);
        var staged = await StagedChangesAsync(dir, null, ct);
        if (staged.Count == 0)
        {
            return false;
        }
        // İhlalde otomatik geri alma yoktur: index ve çalışma ağacı olduğu gibi kalır, kurucu dosyayı kendisi çıkarır.
        ThrowIfProtected(staged, null);
        await ThrowIfChangedSinceListedAsync(dir, listed, staged.Select(s => s.Path).ToList(), ct);
        await RunAsync(dir, [.. Identity, "commit", "-q", "--no-verify", "-m", message], ct);
        return true;
    }

    private async Task<List<string>> ListFilesAsync(string dir, string[] filter, CancellationToken ct) =>
        WorkTreeLinks.ParsePaths(await RunAsync(dir, ["ls-files", "-z", .. filter], ct)).Distinct(StringComparer.Ordinal).ToList();

    /// <summary>Diskteki hâli index'tekinden farklı izlenen dosyalar; silinen dosyayı git iki kez yazar.</summary>
    private Task<List<string>> TrackedChangesAsync(string dir, CancellationToken ct) =>
        ListFilesAsync(dir, ["--modified", "--deleted"], ct);

    /// <summary>
    /// Yalnız verilen yolları, en çok <see cref="AddPathCharacters"/> karakterlik parçalarla ekler. Boş listede git çağrılmaz:
    /// yolsuz `add` bütün ağacı alır. Hata veren parçadan sonrası koşmaz.
    /// </summary>
    private async Task AddAsync(string dir, string mode, List<string> paths, CancellationToken ct)
    {
        for (var start = 0; start < paths.Count;)
        {
            var end = start;
            var length = 0;
            do
            {
                length += paths[end++].Length + 1;
            }
            while (end < paths.Count && length + paths[end].Length + 1 <= AddPathCharacters);
            await RunAsync(dir, ["--literal-pathspecs", "add", mode, "--", .. paths[start..end]], ct);
            start = end;
        }
    }

    /// <summary>
    /// Tarama ile `add` arasındaki yarışı yakalar: duran bağ yeniden taramada, geri alınmış bağ index ile diskin farkında,
    /// listelenen dosyanın yerine gelen klasörün içeriği listede olmayan aşamalı yolda görünür.
    /// </summary>
    private async Task ThrowIfChangedSinceListedAsync(string dir, List<string> listed, List<string> staged, CancellationToken ct)
    {
        WorkTreeLinks.ThrowIfLinked(dir, [.. listed, .. staged]);
        // Windows'ta git klasör adının harf büyüklüğünü index'teki yazıma çevirebilir.
        var known = listed.ToHashSet(OperatingSystem.IsWindows() ? StringComparer.OrdinalIgnoreCase : StringComparer.Ordinal);
        List<string> changed = [.. staged.Where(p => !known.Contains(p)), .. await TrackedChangesAsync(dir, ct)];
        if (changed.Count > 0)
        {
            throw new GitException(ChangedDuringCommitMessage + string.Join(", ", changed.Distinct().Take(WorkTreeLinks.ListedPathLimit)));
        }
    }

    /// <summary>
    /// Önkoşul hatası, aşamalanmış yollar iletide. Yollar yalnız okunur (index ve çalışma ağacına dokunulmaz); okuma
    /// başarısızsa (<see cref="GitException"/>) ileti <see cref="IndexNotOwnedException.DefaultMessage"/> kalır.
    /// </summary>
    private async Task<IndexNotOwnedException> IndexNotOwnedAsync(string dir, CancellationToken ct)
    {
        try
        {
            var staged = await StagedChangesAsync(dir, null, ct);
            return new IndexNotOwnedException(staged.Select(s => s.Path).ToList());
        }
        catch (GitException)
        {
            return new IndexNotOwnedException();
        }
    }

    /// <summary>Doğmuş `HEAD`'de `diff --cached --quiet`; doğmamış `HEAD`'de `ls-files --cached` boş olmalı.</summary>
    private async Task<bool> IndexIsEmptyAsync(string dir, CancellationToken ct)
    {
        var (headExit, _, headError) = await ExecAsync(dir, ["rev-parse", "--verify", "-q", "HEAD"], ct);
        if (headExit is not (0 or 1))
        {
            throw Failure(["rev-parse"], headExit, headError);
        }
        if (headExit == 1)
        {
            return (await RunAsync(dir, ["ls-files", "--cached", "-z"], ct)).Length == 0;
        }
        var (exit, _, stderr) = await ExecAsync(dir, ["diff", "--cached", "--quiet", "--no-ext-diff", "--no-textconv"], ct);
        return exit switch
        {
            0 => true,
            1 => false,
            _ => throw Failure(["diff"], exit, stderr),
        };
    }

    /// <summary>
    /// Aşamalanan değişiklikler (`diff --cached --name-status -z --no-renames`), <paramref name="against"/> verilmişse ona karşı.
    /// Doğmamış `HEAD`'de git boş ağaca karşı karşılaştırır. Çıktı NUL ayrımlı (durum, yol) çiftleridir; tek sayıda alan,
    /// bilinmeyen durum harfi ya da boş yol <see cref="GitException"/> atar (fail-closed).
    /// </summary>
    private async Task<List<(char Status, string Path)>> StagedChangesAsync(string dir, string? against, CancellationToken ct)
    {
        string[] args = ["diff", "--cached", "--name-status", "-z", "--no-renames", "--no-color", .. against is null ? [] : new[] { against }, "--"];
        return ParseNameStatus(await RunAsync(dir, args, ct), UnreadableStagedMessage);
    }

    /// <summary>NUL ayrımlı (durum, yol) çiftleri; yol kırpılmaz. Ayrıştırılamayan çıktı <paramref name="unreadable"/> iletisiyle atılır.</summary>
    private static List<(char Status, string Path)> ParseNameStatus(string output, string unreadable)
    {
        var result = new List<(char, string)>();
        if (output.Length == 0)
        {
            return result;
        }
        if (!output.EndsWith('\0'))
        {
            throw new GitException(unreadable);
        }
        var fields = output[..^1].Split('\0');
        if (fields.Length % 2 != 0)
        {
            throw new GitException(unreadable);
        }
        for (var i = 0; i < fields.Length; i += 2)
        {
            var (status, path) = (fields[i], fields[i + 1]);
            if (status.Length != 1 || !KnownStatuses.Contains(status[0]) || path.Length == 0)
            {
                throw new GitException(unreadable);
            }
            result.Add((status[0], path));
        }
        return result;
    }

    /// <summary>Silinmeyen (<c>D</c> dışı) korumalı her yol ihlaldir; izlenen bir sırrı index'ten çıkarmak engellenmez.</summary>
    private static void ThrowIfProtected(List<(char Status, string Path)> staged, string? context)
    {
        var violations = staged.Where(s => s.Status != 'D' && ProtectedPaths.IsProtectedPath(s.Path)).Select(s => s.Path).ToList();
        if (violations.Count > 0)
        {
            throw new ProtectedPathStagedException(violations, context);
        }
    }

    public async Task CreateBranchAsync(string dir, string name, CancellationToken ct)
    {
        var branch = RefArg(name);
        await ThrowIfLinkedAsync(dir, "refs/heads/main", ct);
        await RunAsync(dir, ["switch", "-q", "-c", branch, "main"], ct);
    }

    public async Task CheckoutAsync(string dir, string name, CancellationToken ct)
    {
        var branch = RefArg(name);
        await ThrowIfLinkedAsync(dir, "refs/heads/" + branch, ct);
        await RunAsync(dir, ["switch", "-q", branch], ct);
    }

    /// <summary>
    /// Git'in dokunacağı yollarda bağ varsa hiçbir şey değiştirmeden <see cref="GitException"/> atar (<see cref="WorkTreeLinks"/>).
    /// Yollar izlenen ve yok sayılmayan dosyalardır; <paramref name="target"/> verilmişse onun ağacı da eklenir, çünkü yok
    /// sayılan bir bağ ilk listede görünmez ama git hedefteki dosyayı onun içinden yazar. Dal tam adıyla (`refs/heads/`)
    /// verilir: aynı adlı etiketin ağacı okunmaz. <paramref name="listed"/> önceden okunmuş yolları ekler.
    /// </summary>
    private async Task ThrowIfLinkedAsync(string dir, string? target, CancellationToken ct, IReadOnlyList<string>? listed = null)
    {
        var paths = WorkTreeLinks.ParsePaths(await RunAsync(dir, ["ls-files", "-z", "--cached", "--others", "--exclude-standard"], ct));
        if (target is not null)
        {
            paths = [.. paths, .. WorkTreeLinks.ParsePaths(await RunAsync(dir, ["ls-tree", "-r", "-z", "--name-only", "--full-tree", target], ct))];
        }
        WorkTreeLinks.ThrowIfLinked(dir, [.. paths, .. listed ?? []]);
    }

    public Task<string> DiffAsync(string dir, string baseRef, string headRef, string? excludePath, CancellationToken ct) =>
        RunAsync(dir, ["diff", "--no-color", "--no-ext-diff", "--no-textconv", $"{RefArg(baseRef)}...{RefArg(headRef)}", .. PathFilter(excludePath)], ct);

    public async Task<IReadOnlyList<string>> ChangedFilesAsync(string dir, string baseRef, string headRef, string? excludePath, CancellationToken ct)
    {
        var output = await RunAsync(dir,
            ["diff", "--no-color", "--no-ext-diff", "--name-only", $"{RefArg(baseRef)}...{RefArg(headRef)}", .. PathFilter(excludePath)], ct);
        return output.Split('\n', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
    }

    public Task EnsureLocalExcludesAsync(string dir, CancellationToken ct)
    {
        try
        {
            ct.ThrowIfCancellationRequested();
            WriteLocalExcludes(dir);
            return Task.CompletedTask;
        }
        catch (Exception ex)
        {
            return Task.FromException(ex);
        }
    }

    /// <summary>Yönetilen bloğu yazar ya da yerinde değiştirir; diğer satırlar olduğu gibi kalır. UTF-8 BOM'suz, <c>\n</c>.</summary>
    private static void WriteLocalExcludes(string dir)
    {
        var gitDir = new DirectoryInfo(Path.Combine(dir, ".git"));
        if (!gitDir.Exists || IsLink(gitDir))
        {
            throw new GitException(".git gerçek bir klasör değil; yerel exclude yazılmadı.");
        }
        var infoDir = new DirectoryInfo(Path.Combine(gitDir.FullName, "info"));
        if ((infoDir.Exists && IsLink(infoDir)) || File.Exists(infoDir.FullName))
        {
            throw new GitException(".git/info gerçek bir klasör değil; yerel exclude yazılmadı.");
        }
        var exclude = new FileInfo(Path.Combine(infoDir.FullName, "exclude"));
        if ((exclude.Exists && IsLink(exclude)) || Directory.Exists(exclude.FullName))
        {
            throw new GitException(".git/info/exclude gerçek bir dosya değil; yerel exclude yazılmadı.");
        }

        var existing = exclude.Exists ? File.ReadAllText(exclude.FullName, Utf8NoBom) : "";
        var updated = WithBlock(existing);
        if (updated == existing)
        {
            return;
        }
        infoDir.Create();
        File.WriteAllText(exclude.FullName, updated, Utf8NoBom);
    }

    private static bool IsLink(FileSystemInfo info) => info.LinkTarget is not null || info.Attributes.HasFlag(FileAttributes.ReparsePoint);

    private static string WithBlock(string existing)
    {
        string[] block = [ProtectedPaths.BlockBegin, .. ProtectedPaths.ExcludePatterns, ProtectedPaths.BlockEnd];
        var lines = existing.Split('\n');
        var begin = Array.FindIndex(lines, l => l.TrimEnd('\r') == ProtectedPaths.BlockBegin);
        if (begin < 0)
        {
            var separator = existing.Length == 0 || existing.EndsWith('\n') ? "" : "\n";
            return existing + separator + string.Join("\n", block) + "\n";
        }
        var end = Array.FindIndex(lines, begin + 1, l => l.TrimEnd('\r') == ProtectedPaths.BlockEnd);
        if (end < 0)
        {
            throw new GitException("Yerel exclude bloğunun bitiş satırı yok; .git/info/exclude elle düzeltilmeli.");
        }
        var result = string.Join("\n", [.. lines[..begin], .. block, .. lines[(end + 1)..]]);
        return result.EndsWith('\n') ? result : result + "\n";
    }

    public async Task<string?> ReadAtMergeBaseAsync(string dir, string baseRef, string headRef, string path, CancellationToken ct)
    {
        var mergeBase = (await RunAsync(dir, ["merge-base", RefArg(baseRef), RefArg(headRef)], ct)).Trim();
        var spec = $"{mergeBase}:{PathArg(path)}";
        var (exit, _, _) = await ExecAsync(dir, ["cat-file", "-e", spec], ct);
        return exit == 0 ? await RunAsync(dir, ["show", spec], ct) : null;
    }

    public async Task<string> MergeBaseAsync(string dir, string baseRef, string headRef, CancellationToken ct) =>
        ObjectId((await RunAsync(dir, ["merge-base", RefArg(baseRef), RefArg(headRef)], ct)).TrimEnd('\n'), "merge-base");

    public async Task<IReadOnlyList<ChangedPath>> ChangedPathsAsync(string dir, string baseRef, string headRef, CancellationToken ct)
    {
        var output = await RunAsync(dir,
            ["diff", "--name-status", "-z", "--no-renames", "--no-color", "--no-ext-diff", "--no-textconv", $"{RefArg(baseRef)}...{RefArg(headRef)}", "--"], ct);
        return [.. ParseNameStatus(output, UnreadableChangedMessage).Select(c => new ChangedPath(c.Status, c.Path))];
    }

    /// <summary>
    /// Önce commit çözülür (geçersizse hata), sonra `ls-tree -z --full-tree` ile tam o yolun girdisi aranır (`--literal-pathspecs`:
    /// yol desen olarak okunmaz). Girdi yoksa yok; tam eşleşen girdi normal dosya blobu değilse ya da yalnız başka yollar döndüyse
    /// okunamadı. Metin `cat-file blob &lt;sha&gt;` ile nesneden okunur.
    /// </summary>
    public async Task<FileRead> ReadFileAsync(string dir, string revision, string path, CancellationToken ct)
    {
        var target = PathArg(path);
        var commit = await ResolveCommitAsync(dir, RefArg(revision), ct);
        var listing = await RunAsync(dir, ["--literal-pathspecs", "ls-tree", "-z", "--full-tree", commit, "--", target], ct);
        if (listing.Length == 0)
        {
            return FileRead.Missing;
        }
        if (!listing.EndsWith('\0'))
        {
            throw new GitException(UnreadableTreeMessage);
        }
        foreach (var record in listing[..^1].Split('\0'))
        {
            var tab = record.IndexOf('\t');
            var meta = tab < 0 ? [] : record[..tab].Split(' ');
            if (meta.Length != 3)
            {
                throw new GitException(UnreadableTreeMessage);
            }
            if (record[(tab + 1)..] != target)
            {
                continue;
            }
            var (mode, type, id) = (meta[0], meta[1], meta[2]);
            return RegularFileModes.Contains(mode) && type == "blob"
                ? FileRead.Of(await RunAsync(dir, ["cat-file", "blob", ObjectId(id, "ls-tree")], ct))
                : FileRead.Unreadable;
        }
        return FileRead.Unreadable;
    }

    /// <summary>Git'in yazdığı nesne kimliği onaltılık olmalı (SHA-1 ya da SHA-256); değilse hata.</summary>
    private static string ObjectId(string value, string source) =>
        value.Length is 40 or 64 && value.All(Uri.IsHexDigit) ? value : throw new GitException($"git {source} geçersiz nesne kimliği döndürdü.");

    /// <summary>Boşsa yalnız `--`; doluysa `-- . :(exclude)&lt;yol&gt;`.</summary>
    private static string[] PathFilter(string? excludePath) =>
        excludePath is null ? ["--"] : ["--", ".", $":(exclude){PathArg(excludePath)}"];

    /// <summary>Seçenek gibi okunabilecek ya da pathspec büyüsü taşıyan yollar reddedilir.</summary>
    private static string PathArg(string path) =>
        string.IsNullOrWhiteSpace(path) || path.StartsWith('-') || path.StartsWith(':') || Path.IsPathRooted(path)
            ? throw new GitException($"Geçersiz yol: {path}")
            : path;

    /// <summary>
    /// Uçlar çözülür ve iletiye yazılır; birleştirme `--no-commit` ile açılır, gerçek sonuç (`HEAD`'e karşı aşamalanan) yol
    /// denetiminden geçer, temizse commit'lenir. Hata ya da ihlalde köprünün az önce açtığı birleştirme `merge --abort` ile geri
    /// alınır. Sınır: denetim uç ağaca bakar; dalın ara commit'lerinde eklenip silinmiş sır geçmişle `main`'e girer (F0-5).
    /// </summary>
    public async Task MergeNoFfAsync(string dir, string branch, string message, CancellationToken ct)
    {
        var mergeHead = Path.Combine(dir, ".git", "MERGE_HEAD");
        var source = await ResolveCommitAsync(dir, RefArg(branch), ct);
        var target = await ResolveCommitAsync(dir, "HEAD", ct);
        if (File.Exists(mergeHead))
        {
            // Köprünün açmadığı birleştirme durumuna dokunulmaz.
            throw new GitException("Depoda yarım kalmış bir birleştirme var; birleştirme başlatılmadı.");
        }
        await ThrowIfLinkedAsync(dir, source, ct);
        var pinned = $"{message}\n\nKaynak: {source}\nHedef: {target}";
        try
        {
            await RunAsync(dir, [.. Identity, "merge", "-q", "--no-ff", "--no-commit", "--no-verify", source], ct);
            if (!File.Exists(mergeHead))
            {
                return; // Dal zaten birleşik: yapılacak bir şey yok.
            }
            ThrowIfProtected(await StagedChangesAsync(dir, "HEAD", ct), $"kaynak {source}, hedef {target}");
            await RunAsync(dir, [.. Identity, "commit", "-q", "--no-verify", "-m", pinned], ct);
        }
        catch
        {
            if (File.Exists(mergeHead))
            {
                try
                {
                    await RunAsync(dir, ["merge", "--abort"], CancellationToken.None);
                }
                catch (Exception)
                {
                    // Geri alma başarısızsa asıl hata korunur.
                }
            }
            throw;
        }
    }

    private async Task<string> ResolveCommitAsync(string dir, string name, CancellationToken ct) =>
        (await RunAsync(dir, ["rev-parse", "--verify", "-q", name + "^{commit}"], ct)).Trim();

    public async Task<string> CurrentBranchAsync(string dir, CancellationToken ct) =>
        (await RunAsync(dir, ["branch", "--show-current"], ct)).Trim();

    public async Task<bool> IsCleanAsync(string dir, CancellationToken ct) =>
        (await RunAsync(dir, ["status", "--porcelain", "--untracked-files=all"], ct)).Length == 0;

    /// <summary>Seçenek gibi okunabilecek dal ve ref adları reddedilir.</summary>
    private static string RefArg(string name) =>
        string.IsNullOrWhiteSpace(name) || name.StartsWith('-')
            ? throw new GitException($"Geçersiz dal ya da ref adı: {name}")
            : name;

    internal async Task<string> RunAsync(string dir, string[] args, CancellationToken ct)
    {
        var (exit, stdout, stderr) = await ExecAsync(dir, args, ct);
        if (exit != 0)
        {
            throw Failure(args, exit, stderr);
        }
        return stdout;
    }

    private static GitException Failure(string[] args, int exit, string stderr)
    {
        var message = stderr.Trim();
        if (message.Length == 0)
        {
            message = $"git {args.FirstOrDefault(a => !a.StartsWith('-') && !a.Contains('='))} çıkış kodu {exit}";
        }
        return new GitException(message.Length > MaxErrorLength ? message[..MaxErrorLength] : message);
    }

    private Task<(int Exit, string Stdout, string Stderr)> ExecAsync(string dir, string[] args, CancellationToken ct) => Exec(dir, args, ct);

    private async Task<(int Exit, string Stdout, string Stderr)> ExecProcessAsync(string dir, string[] args, CancellationToken ct)
    {
        if (!Directory.Exists(dir))
        {
            throw new GitException($"Klasör bulunamadı: {dir}");
        }
        ProcessContainment.EnsureCanStart(_explicitJob);
        var psi = new ProcessStartInfo("git")
        {
            WorkingDirectory = dir,
            RedirectStandardInput = true,
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            StandardOutputEncoding = Utf8NoBom,
            StandardErrorEncoding = Utf8NoBom,
            UseShellExecute = false,
            CreateNoWindow = true,
        };
        foreach (var arg in FixedConfig.Concat(args))
        {
            psi.ArgumentList.Add(arg);
        }
        PrepareEnvironment(psi.Environment);

        using var process = new Process { StartInfo = psi };
        try
        {
            process.Start();
        }
        catch (System.ComponentModel.Win32Exception ex)
        {
            throw new GitException($"git başlatılamadı: {ex.Message}");
        }
        ProcessContainment.Attach(_job, process);
        process.StandardInput.Close();
        var stdoutTask = process.StandardOutput.ReadToEndAsync(ct);
        var stderrTask = process.StandardError.ReadToEndAsync(ct);
        try
        {
            await process.WaitForExitAsync(ct);
            return (process.ExitCode, await stdoutTask, await stderrTask);
        }
        catch (OperationCanceledException)
        {
            try
            {
                process.Kill(entireProcessTree: true);
            }
            catch (InvalidOperationException)
            {
            }
            throw;
        }
    }

    /// <summary>
    /// Ortam izin listesinden kurulur (üst sürecin `GIT_*` değişkenleri de geçmez); istem, düzenleyici ve sayfalayıcı kapatılır.
    /// </summary>
    private void PrepareEnvironment(IDictionary<string, string?> env)
    {
        var extra = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
        {
            ["GIT_TERMINAL_PROMPT"] = "0",
            ["GIT_EDITOR"] = "true",
            ["GIT_SEQUENCE_EDITOR"] = "true",
            ["GIT_PAGER"] = "",
            ["GIT_ASKPASS"] = "",
            ["GCM_INTERACTIVE"] = "never",
        };
        if (_environment is not null)
        {
            foreach (var (key, value) in _environment)
            {
                extra[key] = value;
            }
        }
        ChildEnvironment.Apply(env, ChildEnvironment.Current(), extra);
    }
}
