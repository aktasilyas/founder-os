using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Support;

/// <summary>
/// Bellekte git: dal adı, dal listesi, commit ve birleştirme kayıtları tutar. Değişiklik, klasördeki dosyaların
/// (<c>.git</c> hariç) son commit'teki anlık görüntüyle karşılaştırılmasıdır; dallar ayrı içerik taşımaz. Dal açılırken klasörün
/// anlık görüntüsü dalın tabanı olarak saklanır: <see cref="ChangedFilesAsync"/> ve <see cref="ReadAtMergeBaseAsync"/> ona bakar.
/// </summary>
public sealed class FakeGitClient : IGitClient
{
    private readonly object _lock = new();
    private readonly List<string> _calls = [];
    private readonly HashSet<string> _branches = ["main"];
    private readonly List<(string Branch, string Message)> _commits = [];
    private readonly List<(string Branch, string Message)> _merges = [];
    private readonly Dictionary<string, Dictionary<string, string>> _snapshots = new(StringComparer.OrdinalIgnoreCase);
    private readonly Dictionary<string, Dictionary<string, string>> _branchBases = new(StringComparer.Ordinal);

    /// <summary>Commit iletisi verilir; istisna dönerse <see cref="CommitAllAsync"/> commit atmadan onu atar (çağrı yine kaydedilir).</summary>
    public Func<string, Exception?>? CommitError { get; set; }

    public string Branch { get; private set; } = "main";

    /// <summary>Kilit altında alınmış kopya: işçi iş parçacığı yazarken test güvenle dolaşır.</summary>
    public IReadOnlySet<string> Branches
    {
        get
        {
            lock (_lock)
            {
                return new HashSet<string>(_branches);
            }
        }
    }

    /// <summary>Kilit altında alınmış kopya: işçi iş parçacığı yazarken test güvenle dolaşır.</summary>
    public IReadOnlyList<(string Branch, string Message)> Commits
    {
        get
        {
            lock (_lock)
            {
                return [.. _commits];
            }
        }
    }

    /// <summary>Kilit altında alınmış kopya: işçi iş parçacığı yazarken test güvenle dolaşır.</summary>
    public IReadOnlyList<(string Branch, string Message)> Merges
    {
        get
        {
            lock (_lock)
            {
                return [.. _merges];
            }
        }
    }

    /// <summary>Yöntem adı (ör. <c>CommitAllAsync</c>) ve klasör verilir; true dönerse <see cref="GitException"/> atılır.</summary>
    public Func<string, bool>? FailWhen { get; set; }

    public IReadOnlyList<string> Calls
    {
        get
        {
            lock (_lock)
            {
                return [.. _calls];
            }
        }
    }

    private void Record(string call, string method)
    {
        lock (_lock)
        {
            _calls.Add(call);
        }
        if (FailWhen?.Invoke(method) == true)
        {
            throw new GitException("sahte hata");
        }
    }

    public Task InitAsync(string dir, CancellationToken ct)
    {
        Record("init", nameof(InitAsync));
        Directory.CreateDirectory(Path.Combine(dir, ".git"));
        _snapshots[dir] = [];
        return Task.CompletedTask;
    }

    public Task<bool> CommitAllAsync(string dir, string message, CancellationToken ct)
    {
        Record($"commit {message}", nameof(CommitAllAsync));
        if (CommitError?.Invoke(message) is { } error)
        {
            throw error;
        }
        var now = Scan(dir);
        if (_snapshots.TryGetValue(dir, out var last) && Same(last, now))
        {
            return Task.FromResult(false);
        }
        _snapshots[dir] = now;
        lock (_lock)
        {
            _commits.Add((Branch, message));
        }
        return Task.FromResult(true);
    }

    public Task CreateBranchAsync(string dir, string name, CancellationToken ct)
    {
        Record($"branch {name}", nameof(CreateBranchAsync));
        lock (_lock)
        {
            if (!_branches.Add(name))
            {
                throw new GitException($"dal zaten var: {name}");
            }
        }
        Branch = name;
        _branchBases[name] = Scan(dir);
        return Task.CompletedTask;
    }

    public Task CheckoutAsync(string dir, string name, CancellationToken ct)
    {
        Record($"checkout {name}", nameof(CheckoutAsync));
        lock (_lock)
        {
            if (!_branches.Contains(name))
            {
                throw new GitException($"dal yok: {name}");
            }
        }
        Branch = name;
        return Task.CompletedTask;
    }

    public Task<string> DiffAsync(string dir, string baseRef, string headRef, string? excludePath, CancellationToken ct)
    {
        Record($"diff {baseRef}...{headRef}", nameof(DiffAsync));
        return Task.FromResult(excludePath is null
            ? $"sahte fark {baseRef}...{headRef}\n"
            : $"sahte fark {baseRef}...{headRef} -{excludePath}\n");
    }

    /// <summary>Dal açıldığından bu yana klasörde değişen (eklenen, değişen, silinen) dosyalar; dal burada açılmadıysa boş.</summary>
    public Task<IReadOnlyList<string>> ChangedFilesAsync(string dir, string baseRef, string headRef, string? excludePath, CancellationToken ct)
    {
        Record($"changed {baseRef}...{headRef}", nameof(ChangedFilesAsync));
        if (!_branchBases.TryGetValue(headRef, out var start))
        {
            return Task.FromResult<IReadOnlyList<string>>([]);
        }
        var now = Scan(dir);
        var changed = start.Keys.Union(now.Keys)
            .Where(k => !start.TryGetValue(k, out var a) || !now.TryGetValue(k, out var b) || a != b)
            .Select(k => k.Replace(Path.DirectorySeparatorChar, '/'))
            .Where(k => excludePath is null || !(k == excludePath || k.StartsWith(excludePath + "/", StringComparison.Ordinal)))
            .Order(StringComparer.Ordinal)
            .ToList();
        return Task.FromResult<IReadOnlyList<string>>(changed);
    }

    public Task EnsureLocalExcludesAsync(string dir, CancellationToken ct)
    {
        Record("excludes", nameof(EnsureLocalExcludesAsync));
        return Task.CompletedTask;
    }

    /// <summary>Dal açılırken klasörde olan dosyanın metni; yoksa null.</summary>
    public Task<string?> ReadAtMergeBaseAsync(string dir, string baseRef, string headRef, string path, CancellationToken ct)
    {
        Record($"base {path}", nameof(ReadAtMergeBaseAsync));
        var key = path.Replace('/', Path.DirectorySeparatorChar);
        return Task.FromResult(_branchBases.TryGetValue(headRef, out var start) && start.TryGetValue(key, out var text) ? text : null);
    }

    /// <summary>Sahte ortak ata: <c>taban:&lt;dal&gt;</c>; <see cref="ReadFileAsync"/> bunu dal açılırkenki anlık görüntü olarak okur.</summary>
    public Task<string> MergeBaseAsync(string dir, string baseRef, string headRef, CancellationToken ct)
    {
        Record($"merge-base {baseRef} {headRef}", nameof(MergeBaseAsync));
        return Task.FromResult(MergeBasePrefix + headRef);
    }

    /// <summary><see cref="ChangedFilesAsync"/> ile aynı değişiklikler, durum harfiyle (A, M, D).</summary>
    public Task<IReadOnlyList<ChangedPath>> ChangedPathsAsync(string dir, string baseRef, string headRef, CancellationToken ct)
    {
        Record($"changed-paths {baseRef}...{headRef}", nameof(ChangedPathsAsync));
        if (!_branchBases.TryGetValue(headRef, out var start))
        {
            return Task.FromResult<IReadOnlyList<ChangedPath>>([]);
        }
        var now = Scan(dir);
        var changed = start.Keys.Union(now.Keys)
            .Select(k => (Key: k, Status: !start.ContainsKey(k) ? 'A' : !now.ContainsKey(k) ? 'D' : start[k] != now[k] ? 'M' : ' '))
            .Where(c => c.Status != ' ')
            .Select(c => new ChangedPath(c.Status, c.Key.Replace(Path.DirectorySeparatorChar, '/')))
            .OrderBy(c => c.Path, StringComparer.Ordinal)
            .ToList();
        return Task.FromResult<IReadOnlyList<ChangedPath>>(changed);
    }

    /// <summary>Ortak ata (<see cref="MergeBaseAsync"/>) dal açılırkenki anlık görüntüdür; dal adı klasörün bugünkü hâlidir.</summary>
    public Task<FileRead> ReadFileAsync(string dir, string revision, string path, CancellationToken ct)
    {
        Record($"read {revision}:{path}", nameof(ReadFileAsync));
        var files = revision.StartsWith(MergeBasePrefix, StringComparison.Ordinal)
            ? _branchBases.GetValueOrDefault(revision[MergeBasePrefix.Length..]) ?? []
            : Scan(dir);
        var key = path.Replace('/', Path.DirectorySeparatorChar);
        return Task.FromResult(files.TryGetValue(key, out var text) ? FileRead.Of(text) : FileRead.Missing);
    }

    public const string MergeBasePrefix = "taban:";

    public Task MergeNoFfAsync(string dir, string branch, string message, CancellationToken ct)
    {
        Record($"merge {branch}", nameof(MergeNoFfAsync));
        lock (_lock)
        {
            _merges.Add((branch, message));
        }
        return Task.CompletedTask;
    }

    public Task<string> CurrentBranchAsync(string dir, CancellationToken ct)
    {
        Record("current", nameof(CurrentBranchAsync));
        return Task.FromResult(Branch);
    }

    public Task<bool> IsCleanAsync(string dir, CancellationToken ct)
    {
        Record("status", nameof(IsCleanAsync));
        var last = _snapshots.TryGetValue(dir, out var s) ? s : [];
        return Task.FromResult(Same(last, Scan(dir)));
    }

    /// <summary>Elle dal açar ve ona geçer (açılış kurtarması senaryoları için).</summary>
    public void SetBranch(string name)
    {
        lock (_lock)
        {
            _branches.Add(name);
        }
        Branch = name;
    }

    private static Dictionary<string, string> Scan(string dir)
    {
        var result = new Dictionary<string, string>(StringComparer.Ordinal);
        if (!Directory.Exists(dir))
        {
            return result;
        }
        var gitDir = Path.Combine(dir, ".git") + Path.DirectorySeparatorChar;
        foreach (var file in Directory.EnumerateFiles(dir, "*", SearchOption.AllDirectories))
        {
            if (file.StartsWith(gitDir, StringComparison.OrdinalIgnoreCase))
            {
                continue;
            }
            result[Path.GetRelativePath(dir, file)] = File.ReadAllText(file);
        }
        return result;
    }

    private static bool Same(Dictionary<string, string> a, Dictionary<string, string> b) =>
        a.Count == b.Count && a.All(kv => b.TryGetValue(kv.Key, out var v) && v == kv.Value);
}
