using FounderOs.Bridge.Domain.Docs;

namespace FounderOs.Bridge.Tests.Domain.Docs;

public sealed class PubspecTests
{
    [Fact]
    public void Reads_a_real_flutter_create_pubspec()
    {
        var yaml = File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "Fixtures", "pubspec-ornek.yaml"));

        var packages = Pubspec.Packages(yaml);

        Assert.Equal(new[] { "cupertino_icons", "flutter", "flutter_lints", "flutter_test" }, packages.OrderBy(p => p, StringComparer.Ordinal));
    }

    [Fact]
    public void Nested_keys_comments_and_other_sections_are_not_packages()
    {
        var yaml = "name: x\n" +
                   "environment:\n  sdk: ^3.0.0\n" +
                   "dependencies:\n  # yorum\n\n  flutter:\n    sdk: flutter\n  http: ^1.0.0 # not\n" +
                   "dev_dependencies:\n  test: ^1.0.0\n" +
                   "dependency_overrides:\n  yok: 1.0.0\n" +
                   "flutter:\n  uses-material-design: true\n";

        Assert.Equal(new[] { "flutter", "http", "test" }, Pubspec.Packages(yaml).OrderBy(p => p, StringComparer.Ordinal));
    }

    [Fact]
    public void Empty_text_has_no_packages()
    {
        Assert.Empty(Pubspec.Packages(""));
    }
}
