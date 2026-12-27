using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.Logging.Abstractions;

namespace FounderOs.Bridge.Tests.Infrastructure;

[Collection(ChildProcessProbe.CollectionName)]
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
        var spec = new AgentRunSpec("C:\\p", "istem", JobWorker.ResearchTools, JobWorker.ResearchTools, [],
            "C:\\t\\s.md", TimeSpan.FromMinutes(30));

        var args = ClaudeCliRunner.BuildArguments(spec);

        Assert.Equal(
            ["-p", "--output-format", "stream-json", "--verbose", "--permission-mode", "dontAsk",
             "--safe-mode", "--restricted", "--setting-sources", "", "--strict-mcp-config", "--disable-slash-commands",
             "--tools", "Read,Glob,Grep,WebSearch,WebFetch",
             "--allowedTools", "Read,Glob,Grep,WebSearch,WebFetch",
             "--append-system-prompt-file", "C:\\t\\s.md"],
            args);
        Assert.DoesNotContain(args, a => a.Contains("bare") || a.Contains("bypass") || a.Contains("dangerously"));
        Assert.DoesNotContain("istem", args);
        Assert.DoesNotContain("--disallowedTools", args);
    }

    [Fact]
    public void Tools_and_allowed_rules_come_from_separate_lists_and_disallowed_is_written_when_present()
    {
        var spec = new AgentRunSpec("C:\\p", "istem",
            ["Read", "Glob", "Grep", "Edit", "Write", "Bash"],
            ["Read", "Glob", "Grep", "Edit", "Write", "Bash(flutter *)", "Bash(dart *)"],
            ["Bash(flutter pub publish *)", "Bash(dart pub publish *)"],
            "C:\\t\\s.md", TimeSpan.FromMinutes(45));

        var args = ClaudeCliRunner.BuildArguments(spec).ToList();

        Assert.Equal("Read,Glob,Grep,Edit,Write,Bash", args[args.IndexOf("--tools") + 1]);
        Assert.Equal("Read,Glob,Grep,Edit,Write,Bash(flutter *),Bash(dart *)", args[args.IndexOf("--allowedTools") + 1]);
        Assert.Equal("Bash(flutter pub publish *),Bash(dart pub publish *)", args[args.IndexOf("--disallowedTools") + 1]);
        Assert.Equal("C:\\t\\s.md", args[^1]);
    }

    [Fact]
    public void Environment_drops_api_key_token_and_host_session_variables()
    {
        var env = new Dictionary<string, string?>(StringComparer.OrdinalIgnoreCase)
        {
            ["ANTHROPIC_API_KEY"] = "CANARY-x",
            ["ANTHROPIC_AUTH_TOKEN"] = "CANARY-x",
            ["ANTHROPIC_BASE_URL"] = "CANARY-x",
            ["CLAUDECODE"] = "CANARY-1",
            ["CLAUDE_CODE_ENTRYPOINT"] = "CANARY-x",
            ["PATH"] = "C:/bin",
            ["USERPROFILE"] = "C:/Users/u",
        };
        var target = new Dictionary<string, string?>();

        ChildEnvironment.Apply(target, env);

        Assert.Equal(["PATH", "USERPROFILE"], target.Keys.Order());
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

    [WindowsFact("Süreç kapsama hatasını sınamak için cmd başlatır.")]
    public async Task Job_add_failure_throws_containment_exception()
    {
        var job = new ThrowingJob();
        using var runner = new ClaudeCliRunner(new BridgeOptions { ClaudePath = "cmd" }, NullLogger<ClaudeCliRunner>.Instance, job);
        var spec = new AgentRunSpec(_dir, "istem", ["Read"], ["Read"], [], Path.Combine(_dir, "s.md"), TimeSpan.FromMinutes(1));

        var ex = await Assert.ThrowsAsync<ProcessContainmentException>(() => runner.RunAsync(spec, _ => Task.CompletedTask, CancellationToken.None));

        Assert.Equal(ChildProcessJob.ContainmentFailedMessage, ex.Message);
        Assert.Equal(1, job.Calls);
    }

    [Fact]
    public async Task Uncontained_runner_without_job_starts_nothing_and_throws()
    {
        Assert.False(ChildProcessJob.IsContained);
        var lines = 0;
        using var runner = new ClaudeCliRunner(new BridgeOptions { ClaudePath = "cmd" }, NullLogger<ClaudeCliRunner>.Instance);
        var spec = new AgentRunSpec(_dir, "istem", ["Read"], ["Read"], [], Path.Combine(_dir, "s.md"), TimeSpan.FromMinutes(1));

        var ex = await Assert.ThrowsAsync<ProcessContainmentException>(() =>
            runner.RunAsync(spec, _ => { lines++; return Task.CompletedTask; }, CancellationToken.None));

        Assert.Equal(ChildProcessJob.ContainmentFailedMessage, ex.Message);
        Assert.Equal(0, lines);
    }

    [Fact]
    public void Model_flag_is_absent_when_model_is_null()
    {
        var spec = new AgentRunSpec("C:\\p", "istem", ["Read"], ["Read"], [], "C:\\t\\s.md", TimeSpan.FromMinutes(30));

        Assert.DoesNotContain("--model", ClaudeCliRunner.BuildArguments(spec));
    }

    [Fact]
    public void Model_flag_follows_the_isolation_flags()
    {
        var spec = new AgentRunSpec("C:\\p", "istem", ["Read"], ["Read"], [], "C:\\t\\s.md", TimeSpan.FromMinutes(30), "sonnet");

        var args = ClaudeCliRunner.BuildArguments(spec).ToList();

        Assert.Equal("sonnet", args[args.IndexOf("--model") + 1]);
        Assert.True(args.IndexOf("--model") > args.IndexOf("--disable-slash-commands"));
        foreach (var flag in ClaudeCliRunner.IsolationFlags.Where(f => f.StartsWith("--")))
        {
            Assert.Contains(flag, args);
        }
    }

    [Theory]
    [InlineData("Bridge__Token")]
    [InlineData("bridge__token")]
    public async Task Claude_child_sees_exactly_the_allowed_names_and_no_secret(string tokenName)
    {
        // cmd istem biçimini (PROMPT), sh çalışma klasörünü (PWD) kendi ortamına kendisi yazar.
        string[] addedByShell = OperatingSystem.IsWindows() ? ["PROMPT"] : ["PWD"];
        using var runner = new ClaudeCliRunner(new BridgeOptions { ClaudePath = WriteEnvironmentDump() },
            NullLogger<ClaudeCliRunner>.Instance, TestJobs.Shared);
        var spec = new AgentRunSpec(_dir, "istem", ["Read"], ["Read"], [], Path.Combine(_dir, "s.md"), TimeSpan.FromMinutes(1));

        var output = await ChildProcessProbe.RunWithCanariesAsync(tokenName, async () =>
        {
            var lines = new List<string>();
            var exit = await runner.RunAsync(spec, line => { lines.Add(line); return Task.CompletedTask; }, CancellationToken.None);
            Assert.Equal(0, exit);
            return string.Join('\n', lines);
        });

        ChildProcessProbe.AssertNames(output, [], addedByShell);
    }

    /// <summary>
    /// `claude` yerine geçen betik: argümanları yok sayar, istemi sonuna dek okur (yoksa köprünün stdin yazması kırık
    /// boruya düşebilir) ve ortamını yazar.
    /// </summary>
    private string WriteEnvironmentDump()
    {
        if (OperatingSystem.IsWindows())
        {
            var cmd = Path.Combine(_dir, "ortam.cmd");
            File.WriteAllText(cmd, "@echo off\r\nfindstr \"^\" > nul\r\nset\r\nexit /b 0\r\n");
            return cmd;
        }
        var sh = Path.Combine(_dir, "ortam.sh");
        File.WriteAllText(sh, "#!/bin/sh\ncat > /dev/null\nenv\n");
        File.SetUnixFileMode(sh, UnixFileMode.UserRead | UnixFileMode.UserWrite | UnixFileMode.UserExecute);
        return sh;
    }
}
