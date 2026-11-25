using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Tests.Support;

/// <summary>
/// Bellekte git: dal adı, dal listesi, commit ve birleştirme kayıtları tutar. Değişiklik, klasördeki dosyaların
/// (<c>.git</c> hariç) son commit'teki anlık görüntüyle karşılaştırılmasıdır; dallar ayrı içerik taşımaz.
/// </summary>
public sealed class FakeGitClient : IGitClient
{
    private readonly object _lock = new();
    private readonly List<string> _calls = [];
    private readonly Dictionary<string, Dictionary<string, string>> _snapshots = new(StringComparer.OrdinalIgnoreCase);

    public string Branch { get; private set; } = "main";

    public HashSet<string> Branches { get; } = ["main"];

    public List<(string Branch, string Message)> Commits { get; } = [];

    public List<(string Branch, string Message)> Merges { get; } = [];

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
        var now = Scan(dir);
        if (_snapshots.TryGetValue(dir, out var last) && Same(last, now))
        {
            return Task.FromResult(false);
        }
        _snapshots[dir] = now;
        Commits.Add((Branch, message));
        return Task.FromResult(true);
    }

    public Task CreateBranchAsync(string dir, string name, CancellationToken ct)
    {
        Record($"branch {name}", nameof(CreateBranchAsync));
        if (!Branches.Add(name))
        {
            throw new GitException($"dal zaten var: {name}");
        }
        Branch = name;
        return Task.CompletedTask;
    }

    public Task CheckoutAsync(string dir, string name, CancellationToken ct)
    {
        Record($"checkout {name}", nameof(CheckoutAsync));
        if (!Branches.Contains(name))
        {
            throw new GitException($"dal yok: {name}");
        }
        Branch = name;
        return Task.CompletedTask;
    }

    public Task<string> DiffAsync(string dir, string baseRef, string headRef, CancellationToken ct)
    {
        Record($"diff {baseRef}...{headRef}", nameof(DiffAsync));
        return Task.FromResult($"sahte fark {baseRef}...{headRef}\n");
    }

    public Task MergeNoFfAsync(string dir, string branch, string message, CancellationToken ct)
    {
        Record($"merge {branch}", nameof(MergeNoFfAsync));
        Merges.Add((branch, message));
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
        Branches.Add(name);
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
