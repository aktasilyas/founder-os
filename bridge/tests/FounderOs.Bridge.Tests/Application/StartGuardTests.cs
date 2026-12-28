using System.Diagnostics;
using System.Text;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Tests.Infrastructure;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.Configuration;

namespace FounderOs.Bridge.Tests.Application;

public sealed class StartGuardTests
{
    private const string Key = "Bridge:Unattended";

    [Theory]
    [InlineData("--gozetimsiz")]
    [InlineData("--GOZETIMSIZ")]
    [InlineData("--gozetimsiz=")]
    [InlineData("--gozetimsiz=true")]
    [InlineData("--gozetimsiz=false")]
    [InlineData("--Gozetimsiz=bozuk")]
    [InlineData("--urls", "http://127.0.0.1:0", "--gozetimsiz")]
    public void Flag_argument_is_unattended(params string[] args)
    {
        Assert.True(StartGuard.IsUnattended(args, Sources()));
    }

    [Theory]
    [InlineData()]
    [InlineData("--gozetimsizlik")]
    [InlineData("--gozetimsizlik=true")]
    [InlineData("gozetimsiz")]
    [InlineData("--urls", "http://127.0.0.1:0")]
    public void Other_arguments_are_a_normal_start(params string[] args)
    {
        Assert.False(StartGuard.IsUnattended(args, Sources()));
    }

    [Theory]
    [InlineData("false", false)]
    [InlineData("FALSE", false)]
    [InlineData("true", true)]
    [InlineData("True", true)]
    [InlineData("1", true)]
    [InlineData("0", true)]
    [InlineData("", true)]
    [InlineData(" false", true)]
    [InlineData("bozuk", true)]
    public void Only_false_in_configuration_is_a_normal_start(string value, bool unattended)
    {
        Assert.Equal(unattended, StartGuard.IsUnattended([], Sources((Key, value))));
        Assert.Equal(unattended, StartGuard.IsUnattended([], Sources((Key.ToUpperInvariant(), value))));
    }

    [Theory]
    [InlineData("true", "false", true)]
    [InlineData("false", "true", true)]
    [InlineData("", "false", true)]
    [InlineData("false", "false", false)]
    public void False_in_one_source_does_not_override_another(string first, string second, bool unattended)
    {
        Assert.Equal(unattended, StartGuard.IsUnattended([], Sources((Key, first), (Key, second))));
    }

    [Fact]
    public void Unrelated_settings_are_a_normal_start()
    {
        Assert.False(StartGuard.IsUnattended([], Sources(("Bridge:AllowLocalDecisions", "true"), ("Unattended", "true"))));
    }

    [Fact]
    public void Refusal_writes_the_fixed_text_and_keeps_its_code_when_writing_fails()
    {
        using var error = new StringWriter();
        Assert.Equal(1, StartGuard.Refuse(() => error));
        Assert.Equal(StartGuard.Refused + Environment.NewLine, error.ToString());
        Assert.Equal(1, StartGuard.Refuse(() => throw new IOException("kapalı akış")));
    }

    /// <summary>20 gerçek başlatma (`P0.md` N1 ara kontrolü): sıra, ortam değişkeni (null: verilmez), argümanlar.</summary>
    public static TheoryData<int, string?, string[]> Launches => new()
    {
        { 1, "true", [] },
        { 2, "True", [] },
        { 3, "TRUE", [] },
        { 4, "1", [] },
        { 5, "0", [] },
        { 6, "evet", [] },
        { 7, "bozuk-değer", [] },
        { 8, "true", ["--Bridge:Unattended=false"] },
        { 9, "true", ["--Bridge:Unattended", "false"] },
        { 10, "true", ["--gozetimsizlik"] },
        { 11, null, ["--gozetimsiz"] },
        { 12, null, ["--GOZETIMSIZ"] },
        { 13, null, ["--gozetimsiz=true"] },
        { 14, null, ["--gozetimsiz=false"] },
        { 15, null, ["--gozetimsiz="] },
        { 16, null, ["--gozetimsiz=bozuk-değer"] },
        { 17, null, ["--Bridge:Unattended=true"] },
        { 18, null, ["--bridge:unattended", "1"] },
        { 19, "false", ["--gozetimsiz"] },
        { 20, "false", ["--Bridge:Unattended=true"] },
    };

    [Fact]
    public void There_are_twenty_launches()
    {
        Assert.Equal(20, Launches.Count());
    }

    [Theory]
    [MemberData(nameof(Launches))]
    public async Task Real_entry_refuses_an_unattended_launch(int no, string? unattended, string[] args)
    {
        using var dir = new TempDir($"unattended {no}");
        var db = dir.Combine("bridge.db");

        var (code, stdout, stderr) = await Launch(dir, db, dir.Combine("projeler"), unattended, args);

        Assert.Equal(StartGuard.Refused + Environment.NewLine, stderr);
        Assert.Equal("", stdout);
        Assert.Equal(1, code);
        Assert.False(File.Exists(db));
    }

    [Fact]
    public async Task Real_entry_passes_the_guard_when_the_flag_is_false()
    {
        using var dir = new TempDir("attended");
        var db = dir.Combine("bridge.db");

        var (code, stdout, stderr) = await Launch(dir, db, projectsRoot: "", "false", []);

        // Olağan yol konsol kodlamasını değiştirmez; Windows'ta Türkçe harfler bozulabilir, bu yüzden ASCII parçalar aranır.
        Assert.Contains("- Bridge__ProjectsRoot bo", stderr);
        Assert.DoesNotContain("zetimsiz", stderr);
        Assert.Equal("", stdout);
        Assert.NotEqual(0, code);
        Assert.False(File.Exists(db));
    }

    [Fact]
    public async Task Real_entry_still_runs_the_backup_command_when_the_flag_is_set()
    {
        using var source = new TempDb();
        using var dir = new TempDir("unattended backup");
        MigrationTests.CreatePopulatedV5(source);
        var backup = dir.Combine("yedek.db");

        var (code, stdout, stderr) = await Launch(dir, source.Path, dir.Combine("projeler"), "true", ["yedek", backup]);

        Assert.Equal("", stderr);
        Assert.Equal("Yedek alındı (şema v5)." + Environment.NewLine, stdout);
        Assert.Equal(0, code);
        Assert.True(File.Exists(backup));
    }

    /// <summary>Her çift ayrı bir yapılandırma kaynağıdır.</summary>
    private static IConfigurationRoot Sources(params (string Key, string Value)[] sources)
    {
        var builder = new ConfigurationBuilder();
        foreach (var (key, value) in sources)
        {
            builder.AddInMemoryCollection(new Dictionary<string, string?> { [key] = value });
        }
        return builder.Build();
    }

    private static async Task<(int Code, string Stdout, string Stderr)> Launch(
        TempDir dir, string db, string projectsRoot, string? unattended, string[] args)
    {
        var command = new ProcessStartInfo(Environment.GetEnvironmentVariable("DOTNET_HOST_PATH") ?? "dotnet")
        {
            UseShellExecute = false,
            WorkingDirectory = dir.Path,
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            StandardOutputEncoding = Encoding.UTF8,
            StandardErrorEncoding = Encoding.UTF8,
        };
        command.ArgumentList.Add(typeof(Program).Assembly.Location);
        foreach (var arg in args)
        {
            command.ArgumentList.Add(arg);
        }
        // Canlı ayarları kullanma: köprünün bütün ayarları sentetiktir.
        foreach (var name in command.Environment.Keys.Where(k => k.StartsWith("Bridge__", StringComparison.OrdinalIgnoreCase)).ToList())
        {
            command.Environment.Remove(name);
        }
        command.Environment["DOTNET_CONTENTROOT"] = dir.Path;
        command.Environment["ASPNETCORE_CONTENTROOT"] = dir.Path;
        command.Environment["ASPNETCORE_PREVENTHOSTINGSTARTUP"] = "true";
        command.Environment["Bridge__DbPath"] = db;
        command.Environment["Bridge__Token"] = new string('s', BridgeOptions.MinTokenLength);
        command.Environment["Bridge__ProjectsRoot"] = projectsRoot;
        command.Environment["Bridge__Urls"] = "http://127.0.0.1:0";
        if (unattended is not null)
        {
            command.Environment["Bridge__Unattended"] = unattended;
        }

        using var process = Process.Start(command)!;
        var stdout = process.StandardOutput.ReadToEndAsync();
        var stderr = process.StandardError.ReadToEndAsync();
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(30));
        try
        {
            await process.WaitForExitAsync(timeout.Token);
        }
        catch (OperationCanceledException)
        {
            process.Kill(entireProcessTree: true);
            await process.WaitForExitAsync();
            throw;
        }
        return (process.ExitCode, await stdout, await stderr);
    }
}
