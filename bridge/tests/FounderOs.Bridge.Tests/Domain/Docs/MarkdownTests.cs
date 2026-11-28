using FounderOs.Bridge.Domain.Docs;

namespace FounderOs.Bridge.Tests.Domain.Docs;

public sealed class MarkdownTests
{
    [Theory]
    [InlineData("##Öneri")]
    [InlineData("## Öneri:")]
    [InlineData("## ÖNERİ")]
    [InlineData("## öneri")]
    public void Section_matches_heading_loosely(string heading)
    {
        var text = $"# Başlık\n{heading}\nbir\n\niki\n## Başka\nüç\n";

        Assert.Equal(["bir", "iki"], Markdown.Section(text, "Öneri"));
    }

    [Fact]
    public void Section_is_turkish_i_insensitive()
    {
        Assert.Equal(["x"], Markdown.Section("## Iş Kuralı\nx\n", "iş kuralı"));
        Assert.Equal(["x"], Markdown.Section("## ışık\nx\n", "IŞIK"));
    }

    [Fact]
    public void Section_includes_subheadings_and_ends_at_same_or_higher_level()
    {
        var text = "## A\na1\n### Alt\na2\n# Üst\nu\n";

        Assert.Equal(["a1", "### Alt", "a2"], Markdown.Section(text, "A"));
    }

    [Fact]
    public void Section_ignores_headings_inside_code_fences()
    {
        var text = "## A\na1\n```\n## X\nkod\n```\na2\n## B\nb\n";

        Assert.Equal(["a1", "```", "## X", "kod", "```", "a2"], Markdown.Section(text, "A"));
        Assert.Empty(Markdown.Section(text, "X"));
    }

    [Fact]
    public void Section_returns_empty_when_missing()
    {
        Assert.Empty(Markdown.Section("## A\nx\n", "B"));
        Assert.Empty(Markdown.Section("", "B"));
    }

    [Fact]
    public void Backticked_takes_first_span_and_skips_lines_without()
    {
        var lines = new[] { "- ` lib/a/ ` ve `x`", "- yok", "- `b.dart`: neden `c`" };

        Assert.Equal(["lib/a/", "b.dart"], Markdown.Backticked(lines));
    }

    // P-A Görev 1: çit kuralı (TaskDocument'tan taşındı).
    private static (bool[] Inside, bool Unclosed) Fences(string text)
    {
        var (inside, unclosed) = Markdown.Fences(text.Split('\n'));
        return (inside.ToArray(), unclosed);
    }

    [Fact]
    public void Fences_marks_a_backtick_fence_including_its_markers()
    {
        var (inside, unclosed) = Fences("a\n```\n# x\n```\nb");

        Assert.Equal([false, true, true, true, false], inside);
        Assert.False(unclosed);
    }

    [Fact]
    public void Fences_shorter_run_inside_a_longer_fence_does_not_close_it()
    {
        var (inside, unclosed) = Fences("````\n```\n# x\n````\nb");

        Assert.Equal([true, true, true, true, false], inside);
        Assert.False(unclosed);
    }

    [Fact]
    public void Fences_tilde_fence_is_not_closed_by_backticks()
    {
        var (inside, unclosed) = Fences("~~~\n```\nx\n~~~\nb");

        Assert.Equal([true, true, true, true, false], inside);
        Assert.False(unclosed);
    }

    [Fact]
    public void Fences_info_string_opens_but_does_not_close()
    {
        var (inside, unclosed) = Fences("```dart\nvoid main() {}\n```dart\nx\n```  \nb");

        Assert.Equal([true, true, true, true, true, false], inside);
        Assert.False(unclosed);
    }

    [Fact]
    public void Fences_reports_an_unclosed_fence()
    {
        var (inside, unclosed) = Fences("a\n```\nx\n");

        Assert.Equal([false, true, true, true], inside);
        Assert.True(unclosed);
    }

    [Fact]
    public void Fences_handles_crlf_and_leading_spaces()
    {
        var (inside, unclosed) = Fences("a\r\n  ```\r\nx\r\n```  \r\nb\r\n");

        Assert.Equal([false, true, true, true, false, false], inside);
        Assert.False(unclosed);
    }

    [Fact]
    public void Fences_two_backticks_are_not_a_fence()
    {
        var (inside, unclosed) = Fences("``\nx\n``");

        Assert.Equal([false, false, false], inside);
        Assert.False(unclosed);
    }
}
