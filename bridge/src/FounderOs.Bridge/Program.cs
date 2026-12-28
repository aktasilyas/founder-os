using System.Text.Json;
using System.Text.Json.Serialization;
using FounderOs.Bridge.Api;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Infrastructure;

if (BackupCommand.Handles(args))
{
    Console.OutputEncoding = new System.Text.UTF8Encoding(encoderShouldEmitUTF8Identifier: false);
    var options = new BridgeOptions();
    try
    {
        // Komut ve dosya yolları yapılandırma argümanları değildir.
        var configuration = WebApplication.CreateBuilder().Configuration;
        options.DbPath = configuration[$"{BridgeOptions.SectionName}:{nameof(BridgeOptions.DbPath)}"] ?? options.DbPath;
    }
    catch (Exception ex) when (ex is InvalidDataException or IOException or FormatException
        or InvalidOperationException or UnauthorizedAccessException)
    {
        Console.Out.WriteLine(BackupCommand.ConfigurationFailed);
        Environment.ExitCode = 1;
        return;
    }

    if (BackupCommand.TryRun(args, options, Console.Out, out var exitCode))
    {
        Environment.ExitCode = exitCode;
        return;
    }
}

var builder = WebApplication.CreateBuilder(args);

if (StartGuard.IsUnattended(args, builder.Configuration))
{
    Environment.ExitCode = StartGuard.Refuse(() =>
    {
        Console.OutputEncoding = new System.Text.UTF8Encoding(encoderShouldEmitUTF8Identifier: false);
        return Console.Error;
    });
    return;
}

builder.WebHost.ConfigureKestrel(o => o.Limits.MaxRequestBodySize = ApiMessages.MaxRequestBodyBytes);

var urls = builder.Configuration[$"{BridgeOptions.SectionName}:Urls"];
builder.WebHost.UseUrls((string.IsNullOrWhiteSpace(urls) ? new BridgeOptions().Urls : urls)
    .Split(';', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries));

builder.Services.AddSingleton(sp =>
{
    var options = new BridgeOptions();
    sp.GetRequiredService<IConfiguration>().GetSection(BridgeOptions.SectionName).Bind(options);
    return options;
});
builder.Services.AddSingleton<IClock, SystemClock>();
builder.Services.AddSingleton<IJobStore>(sp =>
{
    var store = new SqliteJobStore(sp.GetRequiredService<BridgeOptions>().DbPath, sp.GetRequiredService<IClock>());
    store.Initialize();
    return store;
});
// Hedef deposu aynı veritabanını kullanır; şemayı iş deposu kurar, bu yüzden önce o çözülür.
builder.Services.AddSingleton<IGoalStore>(sp =>
{
    sp.GetRequiredService<IJobStore>();
    return new SqliteGoalStore(sp.GetRequiredService<BridgeOptions>().DbPath, sp.GetRequiredService<IClock>());
});
builder.Services.AddSingleton(sp =>
    new PairingService(sp.GetRequiredService<IClock>(), sp.GetRequiredService<BridgeOptions>().Token));
builder.Services.AddSingleton<EventHub>();
builder.Services.AddSingleton<JobQueue>();
builder.Services.AddSingleton<IAgentRunner, ClaudeCliRunner>();
builder.Services.AddSingleton<IGitClient>(_ => new GitCliClient());
builder.Services.AddSingleton<ProjectScaffolder>();
builder.Services.AddSingleton<ICommandRunner, ProcessCommandRunner>();
builder.Services.AddSingleton<Verifier>();
builder.Services.AddSingleton<PipelineService>();
builder.Services.AddSingleton<ModelPolicy>();
builder.Services.AddHostedService<JobWorker>();
builder.Services.ConfigureHttpJsonOptions(o =>
    o.SerializerOptions.Converters.Add(new JsonStringEnumConverter(JsonNamingPolicy.CamelCase)));

var app = builder.Build();

var errors = app.Services.GetRequiredService<BridgeOptions>().Validate();
if (errors.Count > 0)
{
    var message = "Köprü ayarları geçersiz, servis açılmadı:\n- " + string.Join("\n- ", errors);
    Console.Error.WriteLine(message);
    throw new InvalidOperationException(message);
}

// Köprü süreci koşulsuz olarak kendi Job Object'ine girer: köprü nasıl ölürse ölsün bütün alt ağaç ölür. Bunu kapatan bir ayar
// yoktur; yalnız test fabrikası kod içinden geçer (`SkipSelfContainmentForTests`).
if (!Program.SkipSelfContainmentForTests)
{
    try
    {
        ChildProcessJob.EnterSelf();
    }
    catch (Exception ex) when (ex is System.ComponentModel.Win32Exception or PlatformNotSupportedException)
    {
        var message = "Köprü süreci Job Object'e alınamadı, servis açılmadı:\n- " + ex.Message;
        Console.Error.WriteLine(message);
        throw new InvalidOperationException(message, ex);
    }
}

// Kod yalnız burada, açılışta konsola yazılır; belirteç hiçbir yere yazılmaz.
Console.WriteLine($"Eşleştirme kodu: {app.Services.GetRequiredService<PairingService>().CurrentCode} ({PairingService.Validity.TotalMinutes:0} dakika geçerli)");

app.UseMiddleware<RequestBodyLimitMiddleware>();
app.UseMiddleware<BearerTokenMiddleware>();
app.MapGet("/api/health", () => Results.Ok(new { status = "ok", activeProjectLimit = ProjectLimits.MaxActiveProjects }));
app.MapPairEndpoints();
app.MapJobEndpoints();
app.MapProjectEndpoints();
app.MapGoalEndpoints();
app.MapDigestEndpoints();

app.Run();

public partial class Program
{
    /// <summary>Yalnız testler kurar (`BridgeFactory`); yapılandırmadan ya da ortamdan okunmaz.</summary>
    internal static bool SkipSelfContainmentForTests;
}
