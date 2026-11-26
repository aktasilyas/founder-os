using FounderOs.Bridge.Infrastructure;

namespace FounderOs.Bridge.Tests.Infrastructure;

public sealed class ChildEnvironmentTests
{
    [Fact]
    public void Only_allowed_names_reach_the_child_and_no_canary_survives()
    {
        var parent = new Dictionary<string, string?>(StringComparer.OrdinalIgnoreCase)
        {
            ["PATH"] = @"C:\x",
            ["SystemRoot"] = @"C:\Windows",
            ["Bridge__Token"] = "CANARY-BRIDGE-7f3a",
            ["STITCH_API_KEY"] = "CANARY-STITCH-91c2",
            ["ANTHROPIC_API_KEY"] = "CANARY-API-0000",
            ["CLAUDE_CODE_OAUTH_TOKEN"] = "CANARY-OAUTH-1111",
            ["GITHUB_TOKEN"] = "CANARY-GH-2222",
            ["FIGMA_TOKEN"] = "CANARY-FIGMA-3333",
        };
        var target = new Dictionary<string, string?> { ["LEFTOVER"] = "CANARY-OLD-4444" };

        ChildEnvironment.Apply(target, parent);

        Assert.Equal(new[] { "PATH", "SystemRoot" }, target.Keys.OrderBy(k => k, StringComparer.Ordinal));
        Assert.DoesNotContain(target.Values, v => v!.Contains("CANARY-"));
    }

    [Theory]
    [InlineData("bridge__token")]
    [InlineData("BRIDGE__TOKEN")]
    public void Token_name_in_any_case_does_not_pass(string name)
    {
        var parent = new Dictionary<string, string?> { [name] = "CANARY-BRIDGE-1", ["PATH"] = "p" };
        var target = new Dictionary<string, string?>();

        ChildEnvironment.Apply(target, parent);

        Assert.Equal(["PATH"], target.Keys);
    }

    [Fact]
    public void Allowed_names_match_case_insensitively()
    {
        var parent = new Dictionary<string, string?> { ["path"] = "p", ["systemroot"] = "r" };
        var target = new Dictionary<string, string?>();

        ChildEnvironment.Apply(target, parent);

        Assert.Equal(2, target.Count);
    }

    [Fact]
    public void Extra_allowed_name_passes_and_is_written_last()
    {
        var parent = new Dictionary<string, string?> { ["HOME"] = "parent" };
        var target = new Dictionary<string, string?>();

        ChildEnvironment.Apply(target, parent, new Dictionary<string, string> { ["GIT_TERMINAL_PROMPT"] = "0", ["HOME"] = "extra" });

        Assert.Equal("0", target["GIT_TERMINAL_PROMPT"]);
        Assert.Equal("extra", target["HOME"]);
    }

    [Theory]
    [InlineData("Bridge__Token")]
    [InlineData("ANTHROPIC_API_KEY")]
    [InlineData("claudecode")]
    [InlineData("STITCH_API_KEY")]
    [InlineData("MY_SECRET")]
    public void Extra_name_outside_the_list_is_rejected(string name)
    {
        var target = new Dictionary<string, string?>();

        Assert.Throws<ArgumentException>(() =>
            ChildEnvironment.Apply(target, new Dictionary<string, string?>(), new Dictionary<string, string> { [name] = "CANARY-X" }));
    }
}
