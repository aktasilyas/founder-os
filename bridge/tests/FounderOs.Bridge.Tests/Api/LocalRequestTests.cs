using System.Net;
using FounderOs.Bridge.Api;

namespace FounderOs.Bridge.Tests.Api;

public sealed class LocalRequestTests
{
    private static IPAddress? Ip(string? text) => text is null ? null : IPAddress.Parse(text);

    [Theory]
    [InlineData(null, "10.0.0.1", true)]
    [InlineData("127.0.0.1", "127.0.0.1", true)]
    [InlineData("::1", "::1", true)]
    [InlineData("100.64.0.5", "100.64.0.5", true)]
    [InlineData("::ffff:100.64.0.5", "100.64.0.5", true)]
    [InlineData("100.64.0.9", "100.64.0.5", false)]
    [InlineData("fd7a::9", "fd7a::5", false)]
    [InlineData("fd7a::5", "fd7a::5", true)]
    [InlineData("100.64.0.9", null, true)]
    public void IsLocal_follows_the_table(string? remote, string? local, bool expected) =>
        Assert.Equal(expected, LocalRequest.IsLocal(Ip(remote), Ip(local)));
}
