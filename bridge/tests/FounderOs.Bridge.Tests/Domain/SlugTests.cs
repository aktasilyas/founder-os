using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class SlugTests
{
    [Theory]
    [InlineData("Not silme", "not-silme")]
    [InlineData("İlk Ekran: Şık!", "ilk-ekran-sik")]
    [InlineData("ÇĞIİÖŞÜ çğıiöşü", "cgiiosu-cgiiosu")]
    [InlineData("  --Çok   boşluk--  ", "cok-bosluk")]
    [InlineData("Sürüm 2 notları", "surum-2-notlari")]
    [InlineData("!!!", "is")]
    [InlineData("", "is")]
    public void Of_maps_turkish_letters_and_collapses_separators(string title, string expected)
    {
        Assert.Equal(expected, Slug.Of(title));
    }

    [Fact]
    public void Of_cuts_to_30_characters()
    {
        var title = string.Join(" ", Enumerable.Repeat("abcdefghij", 6));

        Assert.Equal("abcdefghij-abcdefghij-abcdefgh", Slug.Of(title));
    }

    [Fact]
    public void Of_never_ends_with_a_dash_after_the_cut()
    {
        var title = string.Join(" ", Enumerable.Repeat("abcdefghi", 7));

        var slug = Slug.Of(title);

        Assert.Equal("abcdefghi-abcdefghi-abcdefghi", slug);
        Assert.False(slug.EndsWith('-'));
    }
}
