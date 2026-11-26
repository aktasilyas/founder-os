using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

public sealed class ProjectScaffolderTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;
    private const string Name = "Çiğdem'in Şişe Takibi";
    private const string Idea = "Günlük su içmeyi hatırlatan, ölçülü ve sade bir uygulama. İğne, ğ, ü, ş, ı, ö, ç.";
    private readonly TempDir _tmp = new("iskelet");
    private readonly GitCliClient _git = new(TestJobs.Shared);
    private readonly ProjectScaffolder _scaffolder;

    public ProjectScaffolderTests()
    {
        var options = new BridgeOptions { TemplatesDir = Path.Combine(AppContext.BaseDirectory, "templates", "proje") };
        _scaffolder = new ProjectScaffolder(options, _git);
    }

    public void Dispose() => _tmp.Dispose();

    private string WorkDir => _tmp.Combine("proje");

    [Fact]
    public async Task Creates_template_files_with_placeholders_filled()
    {
        await _scaffolder.CreateAsync(WorkDir, Name, Idea, Ct);

        Assert.True(File.Exists(Path.Combine(WorkDir, "AGENTS.md")));
        Assert.True(File.Exists(Path.Combine(WorkDir, "README.md")));
        Assert.True(File.Exists(Path.Combine(WorkDir, ".gitignore")));
        Assert.True(File.Exists(Path.Combine(WorkDir, "cikti", ".gitkeep")));

        var agents = File.ReadAllText(Path.Combine(WorkDir, "AGENTS.md"));
        var readme = File.ReadAllText(Path.Combine(WorkDir, "README.md"));
        Assert.StartsWith("# " + Name + "\n", agents);
        Assert.Contains("Fikir: " + Idea, agents);
        Assert.StartsWith("# " + Name + "\n\n" + Idea + "\n", readme);
        foreach (var file in Directory.EnumerateFiles(WorkDir, "*", SearchOption.AllDirectories)
                     .Where(f => !f.Contains(Path.DirectorySeparatorChar + ".git" + Path.DirectorySeparatorChar)))
        {
            var bytes = File.ReadAllBytes(file);
            var text = File.ReadAllText(file);
            Assert.DoesNotContain("{{", text);
            Assert.DoesNotContain('\r', text);
            Assert.False(bytes.Length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF, $"BOM: {file}");
        }
    }

    [Fact]
    public async Task Repository_is_on_main_with_one_clean_skeleton_commit_and_no_remote()
    {
        await _scaffolder.CreateAsync(WorkDir, Name, Idea, Ct);

        Assert.Equal("main", await _git.CurrentBranchAsync(WorkDir, Ct));
        Assert.True(await _git.IsCleanAsync(WorkDir, Ct));
        Assert.Equal("1", GitRaw.Run(WorkDir, "rev-list", "--count", "HEAD").Trim());
        Assert.Equal("chore: project skeleton", GitRaw.Run(WorkDir, "log", "-1", "--format=%s").Trim());
        var tracked = GitRaw.Run(WorkDir, "ls-files").Split('\n', StringSplitOptions.RemoveEmptyEntries);
        Assert.Equal([".gitattributes", ".gitignore", "AGENTS.md", "README.md", "cikti/.gitkeep"], tracked.Order(StringComparer.Ordinal));
        Assert.Equal("", GitRaw.Run(WorkDir, "remote").Trim());
    }

    [Fact]
    public async Task Placeholders_inside_the_name_or_idea_are_not_expanded_again()
    {
        await _scaffolder.CreateAsync(WorkDir, "Ad {{FIKIR}}", "Fikir {{PROJE_ADI}}", Ct);

        var readme = File.ReadAllText(Path.Combine(WorkDir, "README.md"));
        Assert.StartsWith("# Ad {{FIKIR}}\n\nFikir {{PROJE_ADI}}\n", readme);
    }

    [Fact]
    public async Task Non_empty_existing_folder_is_rejected_and_left_untouched()
    {
        Directory.CreateDirectory(WorkDir);
        File.WriteAllText(Path.Combine(WorkDir, "eski.txt"), "eski");

        var ex = await Assert.ThrowsAsync<InvalidOperationException>(() => _scaffolder.CreateAsync(WorkDir, Name, Idea, Ct));

        Assert.Equal("Proje klasörü zaten var.", ex.Message);
        Assert.Equal(["eski.txt"], Directory.EnumerateFileSystemEntries(WorkDir).Select(Path.GetFileName));
    }

    [Fact]
    public async Task Existing_empty_folder_is_used()
    {
        Directory.CreateDirectory(WorkDir);

        await _scaffolder.CreateAsync(WorkDir, Name, Idea, Ct);

        Assert.True(File.Exists(Path.Combine(WorkDir, "AGENTS.md")));
        Assert.True(await _git.IsCleanAsync(WorkDir, Ct));
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task Failure_after_touching_the_folder_leaves_it_in_place(bool existedEmpty)
    {
        if (existedEmpty)
        {
            Directory.CreateDirectory(WorkDir);
        }
        var git = new FakeGitClient { FailWhen = method => method == nameof(IGitClient.CommitAllAsync) };
        var scaffolder = new ProjectScaffolder(
            new BridgeOptions { TemplatesDir = Path.Combine(AppContext.BaseDirectory, "templates", "proje") }, git);

        var ex = await Assert.ThrowsAsync<ScaffoldIncompleteException>(() => scaffolder.CreateAsync(WorkDir, Name, Idea, Ct));

        Assert.Equal("proje", ex.FolderName);
        Assert.IsType<GitException>(ex.InnerException);
        Assert.Equal("sahte hata", ex.Message);
        Assert.True(File.Exists(Path.Combine(WorkDir, "AGENTS.md")), "Klasör silinmemeli.");
        Assert.True(Directory.Exists(Path.Combine(WorkDir, ".git")));
    }

    [Fact]
    public async Task Missing_template_is_rejected_before_the_folder_is_created()
    {
        var scaffolder = new ProjectScaffolder(new BridgeOptions { TemplatesDir = _tmp.Combine("sablon-yok") }, _git);

        var ex = await Assert.ThrowsAsync<InvalidOperationException>(() => scaffolder.CreateAsync(WorkDir, Name, Idea, Ct));

        Assert.IsNotType<ScaffoldIncompleteException>(ex);
        Assert.False(Directory.Exists(WorkDir));
    }

    [Fact]
    public async Task Missing_parent_folders_are_created()
    {
        var deep = _tmp.Combine("a", "b", "proje");

        await _scaffolder.CreateAsync(deep, Name, Idea, Ct);

        Assert.Equal("main", await _git.CurrentBranchAsync(deep, Ct));
    }
}
