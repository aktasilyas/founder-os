using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class StageProfilesTests
{
    [Fact]
    public void Research()
    {
        var p = StageProfiles.Of(Stage.Research);

        Assert.Equal("arastirmaci", p.Agent);
        Assert.Equal("arastirmaci.md", p.RoleFile);
        Assert.Equal(["Read", "Glob", "Grep", "WebSearch", "WebFetch"], p.Tools);
        Assert.Equal(p.Tools, p.AllowedTools);
        Assert.Empty(p.DisallowedTools);
        Assert.Equal("cikti/arastirma.md", p.OutputFile);
        Assert.Null(p.Gate);
        Assert.Equal(TimeSpan.FromMinutes(30), p.Timeout);
    }

    [Fact]
    public void Scope()
    {
        var p = StageProfiles.Of(Stage.Scope);

        Assert.Equal("sef", p.Agent);
        Assert.Equal("sef.md", p.RoleFile);
        Assert.Equal(["Read", "Glob", "Grep", "WebSearch", "WebFetch"], p.Tools);
        Assert.Equal(p.Tools, p.AllowedTools);
        Assert.Empty(p.DisallowedTools);
        Assert.Equal("cikti/kapsam.md", p.OutputFile);
        Assert.Equal("kapsam", p.Gate);
        Assert.Equal(TimeSpan.FromMinutes(30), p.Timeout);
    }

    [Fact]
    public void Plan()
    {
        var p = StageProfiles.Of(Stage.Plan);

        Assert.Equal("mimar", p.Agent);
        Assert.Equal("mimar-plan.md", p.RoleFile);
        Assert.Equal(["Read", "Glob", "Grep"], p.Tools);
        Assert.Equal(p.Tools, p.AllowedTools);
        Assert.Empty(p.DisallowedTools);
        Assert.Equal("cikti/mimari.md", p.OutputFile);
        Assert.Equal("plan", p.Gate);
        Assert.Equal(TimeSpan.FromMinutes(30), p.Timeout);
    }

    [Fact]
    public void Spec()
    {
        var p = StageProfiles.Of(Stage.Spec);

        Assert.Equal("mimar", p.Agent);
        Assert.Equal("mimar-gorev.md", p.RoleFile);
        Assert.Equal(["Read", "Glob", "Grep"], p.Tools);
        Assert.Equal(p.Tools, p.AllowedTools);
        Assert.Empty(p.DisallowedTools);
        // Maddenin klasörüne göre: <klasör>/gorev.md.
        Assert.Equal("gorev.md", p.OutputFile);
        Assert.Null(p.Gate);
        Assert.Equal(TimeSpan.FromMinutes(30), p.Timeout);
    }

    [Fact]
    public void Develop()
    {
        var p = StageProfiles.Of(Stage.Develop);

        Assert.Equal("gelistirici", p.Agent);
        Assert.Equal("gelistirici.md", p.RoleFile);
        Assert.Equal(["Read", "Glob", "Grep", "Edit", "Write", "Bash"], p.Tools);
        Assert.Equal(["Read", "Glob", "Grep", "Edit", "Write", "Bash(flutter *)", "Bash(dart *)"], p.AllowedTools);
        Assert.Equal(["Bash(flutter pub publish *)", "Bash(dart pub publish *)"], p.DisallowedTools);
        Assert.Equal("cikti/gelistirme.md", p.OutputFile);
        Assert.Null(p.Gate);
        Assert.Equal(TimeSpan.FromMinutes(45), p.Timeout);
    }

    [Fact]
    public void Review()
    {
        var p = StageProfiles.Of(Stage.Review);

        Assert.Equal("inceleyici", p.Agent);
        Assert.Equal("inceleyici.md", p.RoleFile);
        Assert.Equal(["Read", "Glob", "Grep"], p.Tools);
        Assert.Equal(p.Tools, p.AllowedTools);
        Assert.Empty(p.DisallowedTools);
        Assert.Equal("cikti/inceleme.md", p.OutputFile);
        Assert.Equal("birlestirme", p.Gate);
        Assert.Equal(TimeSpan.FromMinutes(30), p.Timeout);
    }

    [Fact]
    public void Merge_has_no_agent_run()
    {
        var p = StageProfiles.Of(Stage.Merge);

        Assert.Equal("kopru", p.Agent);
        Assert.Null(p.RoleFile);
        Assert.Empty(p.Tools);
        Assert.Empty(p.AllowedTools);
        Assert.Empty(p.DisallowedTools);
        Assert.Null(p.OutputFile);
        Assert.Null(p.Gate);
        Assert.Equal(TimeSpan.FromMinutes(30), p.Timeout);
    }

    [Fact]
    public void Every_stage_has_a_profile_and_role_files_exist()
    {
        foreach (var stage in Enum.GetValues<Stage>())
        {
            var p = StageProfiles.Of(stage);
            if (p.RoleFile is not null)
            {
                Assert.True(File.Exists(Path.Combine(AppContext.BaseDirectory, "roles", p.RoleFile)), p.RoleFile);
            }
        }
    }
}
