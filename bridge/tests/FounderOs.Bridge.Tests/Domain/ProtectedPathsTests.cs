using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public sealed class ProtectedPathsTests
{
    [Theory]
    [InlineData(".env")]
    [InlineData(".ENV")]
    [InlineData(".ENV.local")]
    [InlineData(".env.production")]
    [InlineData("release.keystore")]
    [InlineData("a.JKS")]
    [InlineData("key.properties")]
    [InlineData("KEY.PROPERTIES")]
    [InlineData("x.pem")]
    [InlineData("id.KEY")]
    public void Protected_names(string name) => Assert.True(ProtectedPaths.IsProtectedName(name));

    [Theory]
    [InlineData(".env.example")]
    [InlineData(".ENV.EXAMPLE")]
    [InlineData(".envrc")]
    [InlineData(".environment")]
    [InlineData("notes.txt")]
    [InlineData("environment.dart")]
    [InlineData("app.db")]
    public void Unprotected_names(string name) => Assert.False(ProtectedPaths.IsProtectedName(name));

    [Theory]
    [InlineData("config/.env")]
    [InlineData("a/b/x.jks")]
    [InlineData(".env.local/readme.txt")]
    public void Protected_paths_match_any_component(string path) => Assert.True(ProtectedPaths.IsProtectedPath(path));

    [Theory]
    [InlineData("lib/env.dart")]
    [InlineData("docs/.env.example")]
    public void Unprotected_paths(string path) => Assert.False(ProtectedPaths.IsProtectedPath(path));

    /// <summary>Exclude bloğunun sır satırları ve yol denetimi aynı kaynaktan: her sır kalıbının örnek yolu korumalıdır.</summary>
    [Fact]
    public void Every_secret_line_in_the_exclude_block_has_a_protected_sample_path()
    {
        Assert.NotEmpty(ProtectedPaths.SecretPatterns);
        Assert.Equal(ProtectedPaths.SecretPatterns, ProtectedPaths.ExcludePatterns.Take(ProtectedPaths.SecretPatterns.Count));
        foreach (var pattern in ProtectedPaths.SecretPatterns)
        {
            if (pattern.StartsWith('!'))
            {
                Assert.False(ProtectedPaths.IsProtectedPath(Sample(pattern[1..])), pattern);
                continue;
            }
            Assert.True(ProtectedPaths.IsProtectedPath(Sample(pattern)), pattern);
            Assert.True(ProtectedPaths.IsProtectedPath("alt/" + Sample(pattern)), pattern);
        }
    }

    [Fact]
    public void Exclude_block_is_exactly_the_specified_lines()
    {
        Assert.Equal(
        [
            ".env", ".env.*", "!.env.example", "**/key.properties", "**/*.jks", "**/*.keystore", "**/*.p12", "**/*.pfx", "**/*.pem",
            "**/*.key", "**/*.p8", "**/*.mobileprovision", "**/android/local.properties", "**/android/.gradle/",
            "**/ios/Flutter/Generated.xcconfig", "**/ios/Flutter/flutter_export_environment.sh", "**/ephemeral/", ".flutter-plugins",
            ".flutter-plugins-dependencies",
        ], ProtectedPaths.ExcludePatterns);
        Assert.Equal("# founder-os:begin (köprü yönetir)", ProtectedPaths.BlockBegin);
        Assert.Equal("# founder-os:end", ProtectedPaths.BlockEnd);
    }

    [Fact]
    public void Staged_exception_message_lists_paths()
    {
        var ex = new ProtectedPathStagedException([".env", "a/x.pem"]);

        Assert.Equal("Korumalı dosya commit'e giremez: .env, a/x.pem", ex.Message);
        Assert.Equal([".env", "a/x.pem"], ex.Paths);
    }

    private static string Sample(string pattern) => pattern.Replace("**/", "a/b/").Replace("*", "CANARY-x");
}
