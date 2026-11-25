using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class ProjectIdTests
{
    [Theory]
    [InlineData("not-defteri")]
    [InlineData("a")]
    [InlineData("x1")]
    public void Accepts_valid_ids(string value)
    {
        Assert.True(ProjectId.IsValid(value));
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("-a")]
    [InlineData("A")]
    [InlineData("a_b")]
    [InlineData("../x")]
    [InlineData("a/b")]
    [InlineData("a b")]
    [InlineData("a\n")]
    public void Rejects_invalid_ids(string? value)
    {
        Assert.False(ProjectId.IsValid(value));
    }

    [Fact]
    public void Rejects_41_characters_and_accepts_40()
    {
        Assert.True(ProjectId.IsValid(new string('a', 40)));
        Assert.False(ProjectId.IsValid(new string('a', 41)));
    }
}
