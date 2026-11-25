using FounderOs.Bridge.Application;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

public sealed class BridgeOptionsTests : IDisposable
{
    private static readonly string[] RoleFiles =
        ["degismez-kurallar.md", "arastirmaci.md", "sef.md", "mimar-plan.md", "mimar-gorev.md", "gelistirici.md", "inceleyici.md"];

    private readonly TempDir _tmp = new("ayar");

    public void Dispose() => _tmp.Dispose();

    private static BridgeOptions Valid() => new()
    {
        Token = new string('t', 32),
        ProjectsRoot = "C:\\FounderOS\\projeler",
        RolesDir = Path.Combine(AppContext.BaseDirectory, "roles"),
        TemplatesDir = Path.Combine(AppContext.BaseDirectory, "templates", "proje"),
    };

    [Fact]
    public void Test_output_roles_and_template_are_valid()
    {
        Assert.Empty(Valid().Validate());
    }

    [Fact]
    public void Default_templates_dir_is_a_proje_folder_with_agents_md()
    {
        var dir = BridgeOptions.DefaultTemplatesDir();

        Assert.Equal("proje", Path.GetFileName(dir));
        Assert.True(File.Exists(Path.Combine(dir, "AGENTS.md")));
        Assert.Equal(dir, new BridgeOptions().TemplatesDir);
    }

    [Theory]
    [InlineData("degismez-kurallar.md")]
    [InlineData("arastirmaci.md")]
    [InlineData("sef.md")]
    [InlineData("mimar-plan.md")]
    [InlineData("mimar-gorev.md")]
    [InlineData("gelistirici.md")]
    [InlineData("inceleyici.md")]
    public void Each_missing_role_file_is_reported(string missing)
    {
        var roles = _tmp.Combine("roles-" + missing);
        Directory.CreateDirectory(roles);
        foreach (var file in RoleFiles.Where(f => f != missing))
        {
            File.WriteAllText(Path.Combine(roles, file), "rol");
        }
        var options = Valid();
        options.RolesDir = roles;

        var error = Assert.Single(options.Validate());

        Assert.Contains("Rol dosyası bulunamadı", error);
        Assert.Contains(missing, error);
    }

    [Theory]
    [InlineData("sonnet; rm")]
    [InlineData("")]
    [InlineData("a b")]
    public void Invalid_model_value_is_reported(string model)
    {
        var options = Valid();
        options.Models["gelistirici"] = model;

        var error = Assert.Single(options.Validate());

        Assert.Equal("Bridge__Models__gelistirici geçersiz.", error);
    }

    [Theory]
    [InlineData("sonnet")]
    [InlineData("claude-opus-4-5")]
    [InlineData("opus[1m]")]
    public void Valid_model_values_pass(string model)
    {
        var options = Valid();
        options.Models["mimar"] = model;

        Assert.Empty(options.Validate());
    }

    [Fact]
    public void Invalid_escalation_model_is_reported()
    {
        var options = Valid();
        options.EscalationModel = "opus$";

        Assert.Equal("Bridge__EscalationModel geçersiz.", Assert.Single(options.Validate()));
    }

    [Fact]
    public void Missing_template_folder_is_reported()
    {
        var options = Valid();
        options.TemplatesDir = _tmp.Combine("yok");

        var error = Assert.Single(options.Validate());

        Assert.Contains("Proje şablonu bulunamadı", error);
        Assert.Contains(options.TemplatesDir, error);
    }
}
