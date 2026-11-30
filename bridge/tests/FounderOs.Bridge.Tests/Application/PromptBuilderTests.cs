using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Application;

public class PromptBuilderTests
{
    private const string Idea = "Serbest çalışanlar için not defteri";
    private const string Directive = "Görevin rol dosyasında tanımlı; çalışma klasöründeki `cikti/` belgelerini oku.";
    private const string Folder = "cikti/ozellikler/03-not-silme";
    private const string LessonsHeading = "Geçmiş dersler (önceki incelemelerde tekrar eden bulgular):";
    private static readonly DateTimeOffset T0 = new(2026, 11, 26, 9, 0, 0, TimeSpan.Zero);
    private static readonly Project Project = new("not-defteri", "Not Defteri", Idea, T0);
    private static readonly Feature Item = new("not-defteri", 3, FeatureKind.Feature, "Not silme", "Çöp kutusuna basınca not silinir.", null, T0, null);
    private static readonly Feature FixItem = new("not-defteri", 5, FeatureKind.Fix, "Silme onayı", "Silmeden önce sorsun.", 3, T0, null);
    private static readonly Feature RequestItem = new("not-defteri", 6, FeatureKind.Request, "Arama", "Notlarda arama olsun.", null, T0, null);

    private static Job J(Stage stage, int? seq = null, JobReason reason = JobReason.Initial, string? note = null) =>
        new(Guid.NewGuid(), "not-defteri", stage, Idea, JobStatus.Running, null, null, null, null, T0, T0, seq, reason, note);

    private static string Build(Job job, Feature? feature = null, Feature? refFeature = null, string? lastReview = null,
        IReadOnlyList<string>? issues = null, bool earlierReview = false, IReadOnlyList<string>? lessons = null) =>
        PromptBuilder.Build(new PromptContext(Project, job, feature, refFeature, lastReview, issues ?? [], earlierReview, lessons));

    [Theory]
    [InlineData(Stage.Spec)]
    [InlineData(Stage.Develop)]
    public void Lessons_follow_the_stage_specific_lines(Stage stage)
    {
        var job = J(stage, 3);
        const string firstLesson = "Yalnız görev tanımındaki dosyaları değiştir.";
        const string secondLesson = "Mevcut testleri silme ya da boşaltma.";

        Assert.Equal($"{Build(job, Item)}\n{LessonsHeading}\n- {firstLesson}\n- {secondLesson}",
            Build(job, Item, lessons: [firstLesson, secondLesson]));
    }

    [Theory]
    [InlineData(Stage.Develop, JobReason.VerifyFix, 3)]
    [InlineData(Stage.Develop, JobReason.ReviewFix, 3)]
    [InlineData(Stage.Develop, JobReason.UserFix, 3)]
    [InlineData(Stage.Review, JobReason.Initial, 3)]
    [InlineData(Stage.Spec, JobReason.Initial, null)]
    [InlineData(Stage.Develop, JobReason.Initial, null)]
    public void Ineligible_jobs_keep_the_same_prompt_with_lessons(Stage stage, JobReason reason, int? seq)
    {
        var job = J(stage, seq, reason);
        var feature = seq is null ? null : Item;

        Assert.Equal(Build(job, feature), Build(job, feature, lessons: ["Yalnız görev tanımındaki dosyaları değiştir."]));
    }

    [Theory]
    [InlineData(Stage.Spec)]
    [InlineData(Stage.Develop)]
    public void Lessons_default_to_an_empty_list_and_leave_the_prompt_unchanged(Stage stage)
    {
        var job = J(stage, 3);
        var context = new PromptContext(Project, job, Item, null, null, [], false);

        Assert.Empty(context.Lessons);
        Assert.Equal(PromptBuilder.Build(context), Build(job, Item, lessons: []));
    }

    [Fact]
    public void Directive_is_the_worker_constant()
    {
        Assert.Equal(Directive, JobWorker.StageDirective);
    }

    [Theory]
    [InlineData(Stage.Research)]
    [InlineData(Stage.Scope)]
    [InlineData(Stage.Develop)]
    [InlineData(Stage.Verify)]
    [InlineData(Stage.Review)]
    [InlineData(Stage.Merge)]
    public void Research_first_scope_and_old_jobs_get_idea_and_directive(Stage stage)
    {
        Assert.Equal(Idea + "\n\n" + Directive, Build(J(stage)));
    }

    [Fact]
    public void Revised_scope_carries_the_note()
    {
        Assert.Equal(Idea + "\n\n" + Directive + "\n\nİlyas kapsam için düzeltme istedi: yalnız Android",
            Build(J(Stage.Scope, reason: JobReason.Revise, note: "yalnız Android")));
    }

    [Fact]
    public void First_plan()
    {
        Assert.Equal(Idea + "\n\nKuruluş: mimariyi ve yol haritasını yaz.", Build(J(Stage.Plan)));
    }

    [Fact]
    public void Revised_plan_carries_the_note()
    {
        Assert.Equal(Idea + "\n\nKuruluş: mimariyi ve yol haritasını yaz.\n\nİlyas plan için düzeltme istedi: en çok 4 özellik",
            Build(J(Stage.Plan, reason: JobReason.Revise, note: "en çok 4 özellik")));
    }

    [Fact]
    public void Spec_of_a_feature_without_earlier_review()
    {
        Assert.Equal(
            "Sıradaki iş 3 (özellik): Not silme. Özet: Çöp kutusuna basınca not silinir.\n" +
            "İşin klasörü: cikti/ozellikler/03-not-silme\n" +
            "Son inceleme: yok",
            Build(J(Stage.Spec, 3), Item));
    }

    [Fact]
    public void Spec_of_a_request_with_last_review()
    {
        Assert.Equal(
            "Sıradaki iş 6 (istek): Arama. Özet: Notlarda arama olsun.\n" +
            "İşin klasörü: cikti/ozellikler/06-arama\n" +
            "Son inceleme: cikti/ozellikler/03-not-silme/inceleme.md",
            Build(J(Stage.Spec, 6), RequestItem, lastReview: Folder + "/inceleme.md"));
    }

    [Fact]
    public void Spec_of_a_fix_names_the_fixed_item()
    {
        Assert.Equal(
            "Sıradaki iş 5 (düzeltme): Silme onayı. Özet: Silmeden önce sorsun.\n" +
            "İşin klasörü: cikti/ozellikler/05-silme-onayi\n" +
            "Son inceleme: cikti/ozellikler/03-not-silme/inceleme.md\n" +
            "Düzeltilen iş: 3 (Not silme), klasörü: cikti/ozellikler/03-not-silme",
            Build(J(Stage.Spec, 5), FixItem, Item, Folder + "/inceleme.md"));
    }

    [Fact]
    public void First_develop()
    {
        Assert.Equal(
            "İş 3: Not silme\n" +
            "Görev tanımı: cikti/ozellikler/03-not-silme/gorev.md\n" +
            "Koşu türü: ilk yazım",
            Build(J(Stage.Develop, 3), Item));
    }

    [Fact]
    public void Verify_fix_develop()
    {
        Assert.Equal(
            "İş 3: Not silme\n" +
            "Görev tanımı: cikti/ozellikler/03-not-silme/gorev.md\n" +
            "Koşu türü: doğrulama düzeltmesi\n" +
            "Rapor: cikti/ozellikler/03-not-silme/dogrulama.md",
            Build(J(Stage.Develop, 3, JobReason.VerifyFix), Item));
    }

    [Fact]
    public void Review_fix_develop_lists_the_bridge_findings()
    {
        Assert.Equal(
            "İş 3: Not silme\n" +
            "Görev tanımı: cikti/ozellikler/03-not-silme/gorev.md\n" +
            "Koşu türü: inceleme düzeltmesi\n" +
            "Rapor: cikti/ozellikler/03-not-silme/inceleme.md\n" +
            "Köprünün denetiminde kalanlar:\n" +
            "- İnceleme birleştirilemez dedi.\n" +
            "- Alan dışı dosya: lib/x.dart",
            Build(J(Stage.Develop, 3, JobReason.ReviewFix), Item, issues: ["İnceleme birleştirilemez dedi.", "Alan dışı dosya: lib/x.dart"]));
    }

    [Fact]
    public void User_fix_develop_carries_the_note()
    {
        Assert.Equal(
            "İş 3: Not silme\n" +
            "Görev tanımı: cikti/ozellikler/03-not-silme/gorev.md\n" +
            "Koşu türü: İlyas'ın düzeltme notu\n" +
            "Not: butonu kırmızı yap\n" +
            "Önceki inceleme: cikti/ozellikler/03-not-silme/inceleme.md\n" +
            "Doğrulama raporu (varsa oku): cikti/ozellikler/03-not-silme/dogrulama.md",
            Build(J(Stage.Develop, 3, JobReason.UserFix, "butonu kırmızı yap"), Item));
    }

    [Theory]
    [InlineData(JobReason.Initial)]
    [InlineData(JobReason.ReviewFix)]
    public void Verify_report_line_is_only_in_the_user_fix_prompt(JobReason reason)
    {
        Assert.DoesNotContain("Doğrulama raporu (varsa oku)", Build(J(Stage.Develop, 3, reason), Item));
    }

    [Fact]
    public void First_review()
    {
        Assert.Equal(
            "İş 3: Not silme\n" +
            "Görev tanımı: cikti/ozellikler/03-not-silme/gorev.md\n" +
            "Beyan: cikti/ozellikler/03-not-silme/gelistirme.md\n" +
            "Fark: cikti/ozellikler/03-not-silme/degisiklik.patch",
            Build(J(Stage.Review, 3), Item));
    }

    [Fact]
    public void Review_after_an_earlier_review_says_it_is_a_fix_round()
    {
        Assert.Equal(
            "İş 3: Not silme\n" +
            "Görev tanımı: cikti/ozellikler/03-not-silme/gorev.md\n" +
            "Beyan: cikti/ozellikler/03-not-silme/gelistirme.md\n" +
            "Fark: cikti/ozellikler/03-not-silme/degisiklik.patch\n" +
            "Bu bir düzeltme turu. Önceki rapor: cikti/ozellikler/03-not-silme/inceleme.md",
            Build(J(Stage.Review, 3), Item, earlierReview: true));
    }
}
