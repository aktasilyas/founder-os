using FounderOs.Bridge.Domain.Docs;

namespace FounderOs.Bridge.Tests.Domain.Docs;

public sealed class ReviewDocumentTests
{
    private static string Fixture(string name) => File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "Fixtures", name));

    [Fact]
    public void Mergeable_reads_both_verdicts()
    {
        Assert.True(ReviewDocuments.Mergeable("## Hüküm\nHüküm: birleştirilebilir\n"));
        Assert.False(ReviewDocuments.Mergeable("## Hüküm\nHüküm: düzeltme gerekli\n"));
        Assert.False(ReviewDocuments.Mergeable(Fixture("inceleme-ornek.md")));
    }

    [Fact]
    public void Mergeable_is_null_without_a_verdict_line()
    {
        Assert.Null(ReviewDocuments.Mergeable("## Hüküm\nbirleştirilebilir gibi\n\n## Bulgular\nBulgu yok\n"));
        Assert.Null(ReviewDocuments.Mergeable(""));
        Assert.Null(ReviewDocuments.Mergeable("Hüküm: belki"));
    }

    [Fact]
    public void Mergeable_is_case_and_turkish_i_insensitive()
    {
        Assert.True(ReviewDocuments.Mergeable("HÜKÜM: BİRLEŞTİRİLEBİLİR"));
        Assert.False(ReviewDocuments.Mergeable("hüküm: Düzeltme Gerekli"));
    }

    [Fact]
    public void Conflicting_verdicts_count_as_not_mergeable()
    {
        Assert.False(ReviewDocuments.Mergeable("Hüküm: birleştirilebilir\nHüküm: düzeltme gerekli"));
    }

    // P-A Görev 2: çit içindeki hüküm sayılmaz.
    [Fact]
    public void Verdict_inside_a_fence_is_ignored()
    {
        Assert.Null(ReviewDocuments.Mergeable("Örnek:\n```\nHüküm: birleştirilebilir\n```\n## Bulgular\nBulgu yok\n"));
    }

    [Fact]
    public void Fix_verdict_outside_wins_over_mergeable_inside_a_fence()
    {
        Assert.False(ReviewDocuments.Mergeable("~~~\nHüküm: birleştirilebilir\n~~~\nHüküm: düzeltme gerekli\n"));
    }

    [Fact]
    public void Mergeable_verdict_outside_wins_over_fix_inside_a_fence()
    {
        Assert.True(ReviewDocuments.Mergeable("```text\nHüküm: düzeltme gerekli\n```\nHüküm: birleştirilebilir\n"));
    }

    [Fact]
    public void Verdict_after_an_unclosed_fence_is_ignored()
    {
        Assert.Null(ReviewDocuments.Mergeable("```\nkod\nHüküm: birleştirilebilir\n"));
    }

    [Fact]
    public void BlockingFindings_counts_critical_and_important_with_any_case()
    {
        var review = "## Hüküm\nHüküm: düzeltme gerekli\n\n## Bulgular\n- [KRİTİK] a:1: x\n- [Önemli] b:2: y\n- [küçük] c:3: z\n\n## Doğrulanamayan\n- [kritik] bu sayılmaz\n";

        Assert.Equal(2, ReviewDocuments.BlockingFindings(review));
        Assert.Equal(2, ReviewDocuments.BlockingFindings(Fixture("inceleme-ornek.md")));
    }

    [Fact]
    public void BlockingFindings_is_zero_when_no_findings()
    {
        Assert.Equal(0, ReviewDocuments.BlockingFindings("## Bulgular\nBulgu yok\n"));
        Assert.Equal(0, ReviewDocuments.BlockingFindings(""));
    }
}
