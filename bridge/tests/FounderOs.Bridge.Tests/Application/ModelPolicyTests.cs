using FounderOs.Bridge.Application;
using Microsoft.Extensions.Configuration;

namespace FounderOs.Bridge.Tests.Application;

public sealed class ModelPolicyTests
{
    [Theory]
    [InlineData("arastirmaci", "sonnet")]
    [InlineData("sef", "sonnet")]
    [InlineData("mimar", "opus")]
    [InlineData("gelistirici", "sonnet")]
    [InlineData("inceleyici", "opus")]
    public void Defaults_follow_the_stage_table(string agent, string model)
    {
        Assert.Equal(model, new ModelPolicy(new BridgeOptions()).For(agent));
    }

    [Fact]
    public void Environment_style_override_replaces_one_role_and_keeps_the_others()
    {
        var options = new BridgeOptions();
        new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?> { ["Bridge:Models:gelistirici"] = "haiku" })
            .Build().GetSection(BridgeOptions.SectionName).Bind(options);
        var policy = new ModelPolicy(options);

        Assert.Equal("haiku", policy.For("gelistirici"));
        Assert.Equal("opus", policy.For("inceleyici"));
    }

    [Fact]
    public void Unknown_agent_has_no_model()
    {
        Assert.Null(new ModelPolicy(new BridgeOptions()).For("kopru"));
    }

    [Fact]
    public void Escalation_model_defaults_to_opus()
    {
        Assert.Equal("opus", new BridgeOptions().EscalationModel);
    }
}
