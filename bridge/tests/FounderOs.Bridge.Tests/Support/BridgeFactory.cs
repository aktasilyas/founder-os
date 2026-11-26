using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Data.Sqlite;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace FounderOs.Bridge.Tests.Support;

/// <summary>Geçici veritabanı, geçici proje kökü ve sahte koşucuyla çalışan köprü.</summary>
public sealed class BridgeFactory : WebApplicationFactory<Program>
{
    public const string Token = "test-belirteci-0123456789-abcdefghijklmnop";

    private readonly string _dir = Path.Combine(Path.GetTempPath(), "founder-os-bridge-tests", "api-" + Guid.NewGuid().ToString("N"));

    public FakeAgentRunner Runner { get; } = new() { Lines = Samples.Lines("basit") };

    public FakeCommandRunner Commands { get; } = new();

    public Dictionary<string, string?> Settings { get; }

    /// <summary>Verilirse her isteğin bağlantı adresi olarak yazılır (TestServer varsayılanı null).</summary>
    public System.Net.IPAddress? RemoteIp { get; set; }

    public System.Net.IPAddress? LocalIp { get; set; }

    /// <summary>Verilirse gerçek git istemcisinin yerine geçer (ilk istemciden önce verilmeli).</summary>
    public IGitClient? Git { get; set; }

    /// <summary>Verilirse asıl depoyu sarar (ilk istemciden önce verilmeli).</summary>
    public Func<IJobStore, IJobStore>? WrapStore { get; set; }

    public BridgeFactory()
    {
        // Test süreci kendini Job Object'e almaz; gerçek git istemcisine açık bir job verilir.
        Program.SkipSelfContainmentForTests = true;
        Settings = new Dictionary<string, string?>
        {
            ["Bridge:Token"] = Token,
            ["Bridge:ProjectsRoot"] = Path.Combine(_dir, "projeler"),
            ["Bridge:DbPath"] = Path.Combine(_dir, "bridge.db"),
            ["Bridge:RolesDir"] = Path.Combine(AppContext.BaseDirectory, "roles"),
            ["Bridge:TemplatesDir"] = Path.Combine(AppContext.BaseDirectory, "templates", "proje"),
            ["Bridge:TempDir"] = Path.Combine(_dir, "tmp"),
            ["Bridge:AllowLocalDecisions"] = "true",
        };
    }

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.ConfigureAppConfiguration(c => c.AddInMemoryCollection(Settings));
        builder.ConfigureTestServices(s => s.AddSingleton<IAgentRunner>(Runner)
            .AddSingleton<ICommandRunner>(Commands)
            .AddSingleton<IStartupFilter>(new ConnectionAddressFilter(this))
            .AddSingleton<IGitClient>(Git ?? new GitCliClient(TestJobs.Shared)));
        if (WrapStore is { } wrap)
        {
            builder.ConfigureTestServices(s =>
            {
                var original = s.Last(d => d.ServiceType == typeof(IJobStore));
                s.Remove(original);
                s.AddSingleton<IJobStore>(sp => wrap((IJobStore)original.ImplementationFactory!(sp)));
            });
        }
    }

    private sealed class ConnectionAddressFilter(BridgeFactory factory) : IStartupFilter
    {
        public Action<IApplicationBuilder> Configure(Action<IApplicationBuilder> next) => app =>
        {
            app.Use((context, nextMiddleware) =>
            {
                if (factory.RemoteIp is not null)
                {
                    context.Connection.RemoteIpAddress = factory.RemoteIp;
                }
                if (factory.LocalIp is not null)
                {
                    context.Connection.LocalIpAddress = factory.LocalIp;
                }
                return nextMiddleware();
            });
            next(app);
        };
    }

    public HttpClient CreateAuthorizedClient()
    {
        var client = CreateClient();
        client.DefaultRequestHeaders.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", Token);
        return client;
    }

    protected override void Dispose(bool disposing)
    {
        base.Dispose(disposing);
        SqliteConnection.ClearAllPools();
        // Proje klasörleri git deposudur; nesne dosyaları salt okunur olabilir.
        TempDir.ForceDelete(_dir);
    }
}
