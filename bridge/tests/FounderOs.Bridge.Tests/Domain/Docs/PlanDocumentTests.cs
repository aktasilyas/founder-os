using FounderOs.Bridge.Domain.Docs;

namespace FounderOs.Bridge.Tests.Domain.Docs;

public sealed class PlanDocumentTests
{
    private static string Fixture(string name) => File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "Fixtures", name));

    private static string WithItems(IEnumerable<string> lines) =>
        "# Mimari\n\n## Teknoloji\nx\n\n# Yol haritası\n\n## Özellikler\n" + string.Join("\n", lines) + "\n\n## Sıra gerekçesi\nx\n";

    // P-A Görev 2 (S7 ertelenen bulgu düzeltildi): giriş cümlesi mimari belgeye girmez; belge `# Mimari` ile başlar.
    [Fact]
    public void Preamble_before_the_plan_is_dropped_from_the_architecture_document()
    {
        var (doc, error) = PlanDocuments.Parse("Dosyaları okudum; plan aşağıda.\n\n" + WithItems(["1. Ad: cümle"]));

        Assert.Null(error);
        Assert.StartsWith("# Mimari", doc!.Architecture);
        Assert.DoesNotContain("Dosyaları okudum", doc.Architecture);
    }

    [Fact]
    public void Roadmap_heading_inside_a_fence_is_not_the_split_point()
    {
        var text = "# Mimari\n\n## Yapı\n```markdown\n# Yol haritası\n## Özellikler\n1. Sahte: madde\n```\n\n# Yol haritası\n\n## Özellikler\n1. Gerçek: madde\n";

        var (doc, error) = PlanDocuments.Parse(text);

        Assert.Null(error);
        Assert.Contains("1. Sahte: madde", doc!.Architecture);
        Assert.Equal([("Gerçek", "madde")], doc.Items);
        Assert.StartsWith("# Yol haritası\n\n## Özellikler\n1. Gerçek", doc.Roadmap);
    }

    [Fact]
    public void Roadmap_heading_only_inside_a_fence_is_missing()
    {
        var (doc, error) = PlanDocuments.Parse("# Mimari\n~~~\n# Yol haritası\n## Özellikler\n1. A: b\n~~~\n");

        Assert.Null(doc);
        Assert.Equal("Mimar çıktısında `# Yol haritası` başlığı yok.", error);
    }

    [Fact]
    public void Two_roadmap_headings_outside_fences_are_an_error()
    {
        var (doc, error) = PlanDocuments.Parse(WithItems(["1. A: b"]) + "\n# Yol haritası\n\n## Özellikler\n1. C: d\n");

        Assert.Null(doc);
        Assert.Equal("Mimar çıktısında birden çok `# Yol haritası` başlığı var.", error);
    }

    [Fact]
    public void Unclosed_fence_is_an_error()
    {
        var (doc, error) = PlanDocuments.Parse(WithItems(["1. A: b"]) + "\n```dart\nvoid main() {}\n");

        Assert.Null(doc);
        Assert.Equal("Mimar çıktısında kapanmamış kod çiti var.", error);
    }

    [Fact]
    public void Without_architecture_heading_everything_before_the_split_is_kept()
    {
        var (doc, error) = PlanDocuments.Parse("Giriş cümlesi.\n\n## Teknoloji\nx\n\n# Yol haritası\n\n## Özellikler\n1. A: b\n");

        Assert.Null(error);
        Assert.Equal("Giriş cümlesi.\n\n## Teknoloji\nx", doc!.Architecture);
    }

    [Fact]
    public void Architecture_heading_inside_a_fence_is_not_the_start()
    {
        var text = "Giriş.\n```\n# Mimari\n```\n# Mimari\n\n## Yapı\nx\n\n# Yol haritası\n\n## Özellikler\n1. A: b\n";

        var (doc, error) = PlanDocuments.Parse(text);

        Assert.Null(error);
        Assert.Equal("# Mimari\n\n## Yapı\nx", doc!.Architecture);
    }

    [Fact]
    public void Parses_fixture()
    {
        var (doc, error) = PlanDocuments.Parse(Fixture("plan-ornek.md"));

        Assert.Null(error);
        Assert.NotNull(doc);
        Assert.Equal(4, doc.Items.Count);
        Assert.Equal("Not ekleme ekranı", doc.Items[0].Title);
        Assert.Equal("Alttaki alana not yazıp \"Ekle\"ye basınca not listenin en üstünde görünür.", doc.Items[0].Summary);
        Assert.StartsWith("# Mimari", doc.Architecture);
        Assert.DoesNotContain("Yol haritası", doc.Architecture);
        Assert.StartsWith("# Yol haritası", doc.Roadmap);
        Assert.Contains("## Sıra gerekçesi", doc.Roadmap);
    }

    [Fact]
    public void Parses_real_spike_sample()
    {
        var text = File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "samples", "mimar-plan-ornek.md"));

        var (doc, error) = PlanDocuments.Parse(text);

        Assert.Null(error);
        Assert.NotNull(doc);
        Assert.Equal(4, doc.Items.Count);
        Assert.Equal("Not ekleme ekranı", doc.Items[0].Title);
    }

    [Fact]
    public void Accepts_parenthesis_numbering()
    {
        var (doc, error) = PlanDocuments.Parse(WithItems(["1) Ad: cümle"]));

        Assert.Null(error);
        Assert.Equal(("Ad", "cümle"), doc!.Items[0]);
    }

    [Fact]
    public void Title_ends_at_first_colon_followed_by_space()
    {
        var (doc, _) = PlanDocuments.Parse(WithItems(["1. Not: ekle: sonra sil"]));

        Assert.Equal(("Not", "ekle: sonra sil"), doc!.Items[0]);
    }

    [Fact]
    public void Title_is_truncated_to_60_characters()
    {
        var (doc, _) = PlanDocuments.Parse(WithItems([$"1. {new string('a', 80)}: cümle"]));

        Assert.Equal(60, doc!.Items[0].Title.Length);
    }

    [Fact]
    public void Missing_roadmap_heading_is_an_error()
    {
        var (doc, error) = PlanDocuments.Parse("# Mimari\n\n## Özellikler\n1. A: b\n");

        Assert.Null(doc);
        Assert.Equal("Mimar çıktısında `# Yol haritası` başlığı yok.", error);
    }

    [Fact]
    public void No_numbered_lines_is_an_error()
    {
        var (doc, error) = PlanDocuments.Parse(WithItems(["- Ad: cümle", "Düz satır"]));

        Assert.Null(doc);
        Assert.Equal("Yol haritasında özellik bulunamadı.", error);
    }

    [Fact]
    public void Thirteen_items_is_an_error_and_twelve_is_fine()
    {
        var twelve = Enumerable.Range(1, 12).Select(i => $"{i}. Ad{i}: cümle");
        var thirteen = Enumerable.Range(1, 13).Select(i => $"{i}. Ad{i}: cümle");

        Assert.Null(PlanDocuments.Parse(WithItems(twelve)).Error);
        var (doc, error) = PlanDocuments.Parse(WithItems(thirteen));
        Assert.Null(doc);
        Assert.Equal("Yol haritasında en çok 12 özellik olabilir.", error);
    }
}
