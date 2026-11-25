using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;

namespace FounderOs.Bridge.Tests.Infrastructure;

public sealed class ClaudeCliRunnerTests : IDisposable
{
    private readonly string _dir = Path.Combine(Path.GetTempPath(), "founder-os-bridge-tests", "bin-" + Guid.NewGuid().ToString("N"));

    public ClaudeCliRunnerTests() => Directory.CreateDirectory(_dir);

    public void Dispose()
    {
        try
        {
            Directory.Delete(_dir, recursive: true);
        }
        catch (IOException)
        {
        }
    }

    [Fact]
    public void Arguments_are_the_fixed_command()
    {
        var spec = new AgentRunSpec("C:\\p", "istem", JobWorker.ResearchTools, "C:\\t\\s.md", TimeSpan.FromMinutes(30));

        var args = ClaudeCliRunner.BuildArguments(spec);

        Assert.Equal(
            ["-p", "--output-format", "stream-json", "--verbose", "--permission-mode", "dontAsk",
             "--allowedTools", "Read,Glob,Grep,WebSearch,WebFetch", "--append-system-prompt-file", "C:\\t\\s.md"],
            args);
        Assert.DoesNotContain(args, a => a.Contains("bare") || a.Contains("bypass") || a.Contains("dangerously"));
        Assert.DoesNotContain("istem", args);
    }

    [Fact]
    public void Environment_drops_api_key_token_and_host_session_variables()
    {
        var env = new Dictionary<string, string?>(StringComparer.OrdinalIgnoreCase)
        {
            ["ANTHROPIC_API_KEY"] = "x",
            ["ANTHROPIC_AUTH_TOKEN"] = "x",
            ["ANTHROPIC_BASE_URL"] = "x",
            ["CLAUDECODE"] = "1",
            ["CLAUDE_CODE_ENTRYPOINT"] = "x",
            ["PATH"] = "C:\\bin",
            ["USERPROFILE"] = "C:\\Users\\u",
        };

        ClaudeCliRunner.SanitizeEnvironment(env);

        Assert.Equal(["PATH", "USERPROFILE"], env.Keys.Order());
    }

    [Fact]
    public void Npm_cmd_wrapper_resolves_to_native_exe()
    {
        var cmd = Touch("claude.cmd");
        var exe = Touch(Path.Combine("node_modules", "@anthropic-ai", "claude-code", "bin", "claude.exe"));

        Assert.Equal(exe, ClaudeCliRunner.ResolveExecutable("claude", _dir));
        Assert.Equal(exe, ClaudeCliRunner.ResolveExecutable(cmd, null));
    }

    [Fact]
    public void Exe_on_path_is_preferred_and_unknown_name_is_left_alone()
    {
        Touch("claude.cmd");
        var exe = Touch("claude.exe");

        Assert.Equal(exe, ClaudeCliRunner.ResolveExecutable("claude", "Z:\\yok" + Path.PathSeparator + _dir));
        Assert.Equal("claude", ClaudeCliRunner.ResolveExecutable("claude", "Z:\\yok"));
    }

    private string Touch(string relative)
    {
        var path = Path.Combine(_dir, relative);
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);
        File.WriteAllText(path, "");
        return path;
    }
}
