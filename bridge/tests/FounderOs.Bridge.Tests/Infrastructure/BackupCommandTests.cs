using System.Diagnostics;
using System.Text;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Infrastructure;

public sealed class BackupCommandTests
{
    [Fact]
    public void Commands_use_configured_source_and_accept_paths_with_spaces()
    {
        using var source = new TempDb();
        using var dir = new TempDir("command paths");
        MigrationTests.CreatePopulatedV5(source);
        var options = new BridgeOptions { DbPath = source.Path };
        var backup = dir.Combine("yedek dosyası.db");
        var restored = dir.Combine("geri yüklenen.db");

        AssertCommand(["yedek", backup], options, 0, "Yedek alındı (şema v5).");
        AssertCommand(["geri-yukle", backup, restored], options, 0, "Geri yükleme tamamlandı (şema v6).");
        Assert.True(File.Exists(restored));
    }

    [Theory]
    [InlineData("yedek", 0, "Kullanım: yedek <hedef>")]
    [InlineData("yedek", 2, "Kullanım: yedek <hedef>")]
    [InlineData("geri-yukle", 1, "Kullanım: geri-yukle <yedek> <hedef>")]
    [InlineData("geri-yukle", 3, "Kullanım: geri-yukle <yedek> <hedef>")]
    public void Too_few_or_too_many_operands_print_usage(string command, int operandCount, string message)
    {
        var args = new[] { command }.Concat(Enumerable.Repeat("sır-örneği", operandCount)).ToArray();
        AssertCommand(args, new BridgeOptions(), 1, message);
    }

    [Fact]
    public void Conflict_and_corruption_print_fixed_messages()
    {
        using var source = new TempDb();
        using var dir = new TempDir("command errors");
        MigrationTests.CreatePopulatedV5(source);
        var backup = dir.Combine("yedek.db");
        var corrupt = dir.Combine("gizli-değer.db");
        var target = dir.Combine("hedef.db");
        File.WriteAllText(backup, "dokunma");
        File.WriteAllText(corrupt, new string('x', 512));
        var options = new BridgeOptions { DbPath = source.Path, Token = "sır-örneği" };

        AssertCommand(["yedek", backup], options, 1, "Hedef veya hedefin WAL, SHM ya da günlük (-journal) dosyası zaten var.");
        AssertCommand(["geri-yukle", corrupt, target], options, 1, "Veritabanı bütünlük denetiminden geçmedi.");
        Assert.Equal("dokunma", File.ReadAllText(backup));
        Assert.False(File.Exists(target));
    }

    [Theory]
    [InlineData()]
    [InlineData("--urls", "http://127.0.0.1:0")]
    [InlineData("--environment", "Development", "yedek")]
    [InlineData("YEDEK")]
    public void Server_arguments_are_left_to_the_normal_entry_path(params string[] args)
    {
        using var output = new StringWriter();
        Assert.False(BackupCommand.TryRun(args, new BridgeOptions(), output, out _));
        Assert.Empty(output.ToString());
    }

    [Fact]
    public async Task Real_entry_dispatches_commands_without_starting_the_server()
    {
        using var source = new TempDb();
        using var dir = new TempDir("real command entry");
        MigrationTests.CreatePopulatedV5(source);
        var backup = dir.Combine("yedek dosyası.db");
        var restored = dir.Combine("geri yüklenen.db");

        await AssertEntry(dir.Path, source.Path, ["yedek", backup], 0, "Yedek alındı (şema v5).");
        await AssertEntry(dir.Path, source.Path, ["geri-yukle", backup, restored], 0, "Geri yükleme tamamlandı (şema v6).");
        await AssertEntry(dir.Path, source.Path, ["yedek", backup], 1, "Hedef veya hedefin WAL, SHM ya da günlük (-journal) dosyası zaten var.");
        Assert.True(File.Exists(restored));
    }

    [Fact]
    public async Task Real_entry_does_not_leak_malformed_configuration()
    {
        using var dir = new TempDir("malformed command config");
        File.WriteAllText(dir.Combine("appsettings.json"), """{ "Bridge": { "Token": "sır-örneği", """);
        await AssertEntry(dir.Path, dir.Combine("unused.db"), ["yedek", dir.Combine("unused backup.db")], 1,
            "Köprü yedek ayarları okunamadı.");
    }

    private static void AssertCommand(string[] args, BridgeOptions options, int code, string message)
    {
        using var output = new StringWriter();
        Assert.True(BackupCommand.TryRun(args, options, output, out var exitCode));
        Assert.Equal(code, exitCode);
        Assert.Equal(message + Environment.NewLine, output.ToString());
    }

    private static async Task AssertEntry(string workingDir, string source, string[] args, int code, string message)
    {
        var command = new ProcessStartInfo(Environment.GetEnvironmentVariable("DOTNET_HOST_PATH") ?? "dotnet")
        {
            UseShellExecute = false,
            WorkingDirectory = workingDir,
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
        command.Environment["DOTNET_CONTENTROOT"] = workingDir;
        command.Environment["ASPNETCORE_CONTENTROOT"] = workingDir;
        command.Environment["ASPNETCORE_PREVENTHOSTINGSTARTUP"] = "true";
        // Canlı ayarları kullanma. Normal sunucu yolu bu sentetik ayarlarla doğrulamadan geçemez.
        command.Environment["Bridge__DbPath"] = source;
        command.Environment["Bridge__Token"] = "sır-örneği";
        command.Environment["Bridge__ProjectsRoot"] = "";
        command.Environment["Bridge__AllowLocalDecisions"] = "bozuk-sunucu-ayarı";

        using var process = Process.Start(command)!;
        var stdout = process.StandardOutput.ReadToEndAsync();
        var stderr = process.StandardError.ReadToEndAsync();
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(15));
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
        Assert.Equal("", await stderr);
        Assert.Equal(message + Environment.NewLine, await stdout);
        Assert.Equal(code, process.ExitCode);
    }
}
