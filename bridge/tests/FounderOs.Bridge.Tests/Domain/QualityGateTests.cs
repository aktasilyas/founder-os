using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public sealed class QualityGateTests
{
    private const string GoodReview = "## Hüküm\nHüküm: birleştirilebilir\n\n## Bulgular\n- [küçük] a:1: ad\n";
    private const string BadReview = "## Hüküm\nHüküm: düzeltme gerekli\n\n## Bulgular\n- [küçük] a:1: ad\n";

    private const string Architecture = "# Mimari\n\n## Bağımlılıklar\n- `path_provider`: belge klasörü\n- `cupertino_icons`: varsayılan\n\n## Kararlar\nYok\n";

    private const string Pubspec = "name: x\ndependencies:\n  flutter:\n    sdk: flutter\n  path_provider: ^2.0.0\n  cupertino_icons: ^1.0.8\ndev_dependencies:\n  flutter_test:\n    sdk: flutter\n  flutter_lints: ^6.0.0\n";

    private static string Task(string places, string newDeps = "Yok") =>
        $"# Görev: x\n\n## Dokunulacak yerler\n{places}\n\n## Yeni bağımlılık\n{newDeps}\n\n## Notlar\nYok\n";

    private static QualityInput Clean(
        bool verifyRan = true,
        string? review = null,
        string? task = null,
        string[]? files = null,
        string? pubspec = Pubspec,
        string? basePubspec = null,
        string architecture = Architecture) =>
        new(verifyRan, review ?? GoodReview, task ?? Task("- `lib/a/`\n- `pubspec.yaml`"), architecture,
            files ?? ["lib/a/x.dart", "pubspec.yaml", "pubspec.lock"], pubspec, basePubspec);

    [Fact]
    public void Clean_input_passes()
    {
        var verdict = QualityGate.Evaluate(Clean());

        Assert.True(verdict.Passed);
        Assert.Empty(verdict.Issues);
        Assert.False(verdict.Fixable);
    }

    [Fact]
    public void Verification_not_run_fails_and_is_not_fixable()
    {
        var verdict = QualityGate.Evaluate(Clean(verifyRan: false));

        Assert.False(verdict.Passed);
        Assert.Equal(["Doğrulama koşulmadı."], verdict.Issues);
        Assert.False(verdict.Fixable);
    }

    [Fact]
    public void Fix_verdict_fails_and_is_fixable()
    {
        var verdict = QualityGate.Evaluate(Clean(review: BadReview));

        Assert.False(verdict.Passed);
        Assert.Equal(["İnceleyicinin hükmü: düzeltme gerekli."], verdict.Issues);
        Assert.True(verdict.Fixable);
    }

    [Fact]
    public void Unreadable_verdict_fails_and_is_not_fixable()
    {
        var verdict = QualityGate.Evaluate(Clean(review: "## Bulgular\nBulgu yok\n"));

        Assert.Equal(["İnceleyicinin hükmü okunamadı."], verdict.Issues);
        Assert.False(verdict.Fixable);
    }

    [Fact]
    public void Blocking_findings_fail_even_with_a_mergeable_verdict()
    {
        var review = "Hüküm: birleştirilebilir\n\n## Bulgular\n- [KRİTİK] a:1: x\n- [Önemli] b:2: y\n- [küçük] c:3: z\n";

        var verdict = QualityGate.Evaluate(Clean(review: review));

        Assert.Equal(["Kritik ya da önemli bulgu var: 2."], verdict.Issues);
        Assert.True(verdict.Fixable);
    }

    [Fact]
    public void A_single_file_outside_the_scope_fails()
    {
        var verdict = QualityGate.Evaluate(Clean(files: ["lib/a/x.dart", "lib/b.dart"]));

        Assert.Equal(["Görev tanımı dışında değişen dosya: lib/b.dart"], verdict.Issues);
        Assert.True(verdict.Fixable);
    }

    [Fact]
    public void Five_files_outside_the_scope_list_three_and_count_the_rest()
    {
        var verdict = QualityGate.Evaluate(Clean(files: ["z1", "z2", "z3", "z4", "z5"]));

        Assert.Equal(["Görev tanımı dışında değişen dosya: z1, z2, z3 (+2 dosya)"], verdict.Issues);
    }

    [Fact]
    public void Star_allows_everything()
    {
        var verdict = QualityGate.Evaluate(Clean(task: Task("- `*`"), files: ["lib/a.dart", "android/x.gradle"]));

        Assert.True(verdict.Passed);
    }

    [Fact]
    public void Directory_prefix_needs_the_trailing_slash_boundary()
    {
        var verdict = QualityGate.Evaluate(Clean(files: ["lib/ab.dart"]));

        Assert.Equal(["Görev tanımı dışında değişen dosya: lib/ab.dart"], verdict.Issues);
    }

    [Fact]
    public void Exact_file_match_is_case_sensitive_and_lock_file_is_always_allowed()
    {
        Assert.Equal(
            ["Görev tanımı dışında değişen dosya: Pubspec.yaml"],
            QualityGate.Evaluate(Clean(files: ["Pubspec.yaml", "pubspec.lock"])).Issues);
    }

    [Fact]
    public void Empty_places_section_makes_every_file_out_of_scope_except_the_lock_file()
    {
        var verdict = QualityGate.Evaluate(Clean(task: Task("Yok"), files: ["lib/a.dart", "pubspec.lock"]));

        Assert.Equal(["Görev tanımı dışında değişen dosya: lib/a.dart"], verdict.Issues);
    }

    [Fact]
    public void Backslash_paths_are_normalised()
    {
        Assert.True(QualityGate.Evaluate(Clean(files: [@"lib\a\x.dart"])).Passed);
    }

    [Fact]
    public void Unapproved_package_fails_and_is_fixable()
    {
        var pubspec = Pubspec.Replace("  path_provider: ^2.0.0\n", "  path_provider: ^2.0.0\n  zeta: ^1.0.0\n  alfa: ^1.0.0\n");

        var verdict = QualityGate.Evaluate(Clean(pubspec: pubspec));

        Assert.Equal(["Onaylı olmayan paket: alfa, zeta."], verdict.Issues);
        Assert.True(verdict.Fixable);
    }

    [Fact]
    public void Package_declared_in_the_task_waits_for_approval_and_is_not_fixable()
    {
        var pubspec = Pubspec.Replace("  path_provider: ^2.0.0\n", "  path_provider: ^2.0.0\n  uuid: ^4.0.0\n");
        var task = Task("- `lib/a/`\n- `pubspec.yaml`", "- `uuid`: kimlik için");

        var verdict = QualityGate.Evaluate(Clean(task: task, pubspec: pubspec));

        Assert.Equal(["Yeni paket İlyas'ın onayını bekliyor: uuid."], verdict.Issues);
        Assert.False(verdict.Fixable);
    }

    [Fact]
    public void Declared_and_undeclared_new_packages_report_both_reasons()
    {
        var pubspec = Pubspec.Replace("  path_provider: ^2.0.0\n", "  path_provider: ^2.0.0\n  uuid: ^4.0.0\n  zeta: ^1.0.0\n");
        var task = Task("- `lib/a/`\n- `pubspec.yaml`", "- `uuid`: kimlik için");

        var verdict = QualityGate.Evaluate(Clean(task: task, pubspec: pubspec));

        Assert.Equal(["Onaylı olmayan paket: zeta.", "Yeni paket İlyas'ın onayını bekliyor: uuid."], verdict.Issues);
        Assert.True(verdict.Fixable);
    }

    [Fact]
    public void Task_fixture_defines_scope_and_declared_package()
    {
        var task = File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "Fixtures", "gorev-ornek.md"));
        var pubspec = Pubspec.Replace("  path_provider: ^2.0.0\n", "  path_provider: ^2.0.0\n  uuid: ^4.0.0\n");

        var verdict = QualityGate.Evaluate(Clean(task: task, files: ["lib/src/data/store.dart", "test/data/store_test.dart", "pubspec.yaml"], pubspec: pubspec));

        Assert.Equal(["Yeni paket İlyas'ın onayını bekliyor: uuid."], verdict.Issues);
    }

    [Fact]
    public void Null_pubspec_skips_the_package_check()
    {
        Assert.True(QualityGate.Evaluate(Clean(pubspec: null)).Passed);
    }

    [Fact]
    public void Reasons_come_in_the_documented_order()
    {
        var verdict = QualityGate.Evaluate(Clean(
            verifyRan: false,
            review: BadReview + "- [önemli] b:1: y\n",
            files: ["x.dart"],
            pubspec: Pubspec.Replace("  path_provider", "  zeta: ^1.0.0\n  path_provider")));

        Assert.Equal(
            [
                "Doğrulama koşulmadı.",
                "İnceleyicinin hükmü: düzeltme gerekli.",
                "Kritik ya da önemli bulgu var: 1.",
                "Görev tanımı dışında değişen dosya: x.dart",
                "Onaylı olmayan paket: zeta.",
            ],
            verdict.Issues);
    }

    [Fact]
    public void Packages_already_on_main_are_neither_unapproved_nor_waiting()
    {
        var pubspec = Pubspec.Replace("  path_provider: ^2.0.0\n", "  path_provider: ^2.0.0\n  uuid: ^4.0.0\n  zeta: ^1.0.0\n");
        var task = Task("- `lib/a/`\n- `pubspec.yaml`", "- `uuid`: kimlik için");

        var verdict = QualityGate.Evaluate(Clean(task: task, pubspec: pubspec, basePubspec: pubspec));

        Assert.True(verdict.Passed);
        Assert.Empty(verdict.Issues);
    }

    [Fact]
    public void Base_pubspec_only_excuses_its_own_packages()
    {
        var pubspec = Pubspec.Replace("  path_provider: ^2.0.0\n", "  path_provider: ^2.0.0\n  uuid: ^4.0.0\n  zeta: ^1.0.0\n");
        var basePubspec = Pubspec.Replace("  path_provider: ^2.0.0\n", "  path_provider: ^2.0.0\n  zeta: ^1.0.0\n");

        var verdict = QualityGate.Evaluate(Clean(pubspec: pubspec, basePubspec: basePubspec));

        Assert.Equal(["Onaylı olmayan paket: uuid."], verdict.Issues);
    }

    [Fact]
    public void Null_base_pubspec_keeps_the_check_as_before()
    {
        // İlk işte `main`'de `pubspec.yaml` yoktur: BasePubspec null.
        var pubspec = Pubspec.Replace("  path_provider: ^2.0.0\n", "  path_provider: ^2.0.0\n  zeta: ^1.0.0\n");

        var verdict = QualityGate.Evaluate(Clean(pubspec: pubspec, basePubspec: null));

        Assert.Equal(["Onaylı olmayan paket: zeta."], verdict.Issues);
        Assert.True(verdict.Fixable);
    }

    [Fact]
    public void Cupertino_icons_is_an_sdk_exception()
    {
        var architecture = "# Mimari\n\n## Bağımlılıklar\n- `path_provider`: belge klasörü\n\n## Kararlar\nYok\n";

        var verdict = QualityGate.Evaluate(Clean(architecture: architecture));

        Assert.True(verdict.Passed);
    }

    [Fact]
    [Trait("F0-5", "kapali")]
    public void F0_5_kapali_only_a_test_file_changed_with_fewer_tests_fails()
    {
        // P-F: test dosyası boşaltılınca (taban sayısına göre azalma) hüküm geçmez ve düzeltilebilir değildir.
        var verdict = QualityGate.Evaluate(Clean(task: Task("- `lib/a/`\n- `test/`"), files: ["test/a_test.dart"], pubspec: null)
            with
        { TestFiles = [new TestFileCount("test/a_test.dart", 1, 0)] });

        Assert.False(verdict.Passed);
        Assert.Equal(["Test azaldı: test/a_test.dart (1 → 0)"], verdict.Issues);
        Assert.False(verdict.Fixable);
    }

    [Fact]
    [Trait("F0-5", "kapali")]
    public void F0_5_kapali_code_and_test_file_changed_with_fewer_tests_fails()
    {
        // P-F: kodla birlikte değişen test dosyasında test azaldıysa hüküm geçmez ve düzeltilebilir değildir.
        var verdict = QualityGate.Evaluate(Clean(task: Task("- `lib/a/`\n- `test/`"), files: ["lib/a/x.dart", "test/a_test.dart"], pubspec: null)
            with
        { TestFiles = [new TestFileCount("test/a_test.dart", 4, 2)] });

        Assert.False(verdict.Passed);
        Assert.Equal(["Test azaldı: test/a_test.dart (4 → 2)"], verdict.Issues);
        Assert.False(verdict.Fixable);
    }

    private static QualityInput WithTests(params TestFileCount[] files) =>
        Clean(task: Task("- `lib/a/`\n- `test/`"), files: ["lib/a/x.dart", .. files.Select(f => f.Path)], pubspec: null) with { TestFiles = files };

    [Fact]
    public void Equal_or_more_tests_pass()
    {
        var verdict = QualityGate.Evaluate(WithTests(new TestFileCount("test/a_test.dart", 3, 3), new TestFileCount("test/b_test.dart", 1, 4), new TestFileCount("test/c_test.dart", 0, 2)));

        Assert.True(verdict.Passed);
        Assert.Empty(verdict.Issues);
        Assert.False(verdict.Fixable);
    }

    [Fact]
    public void Deleted_test_file_with_tests_fails()
    {
        var verdict = QualityGate.Evaluate(WithTests(new TestFileCount("test/a_test.dart", 3, 0)));

        Assert.False(verdict.Passed);
        Assert.Equal(["Test azaldı: test/a_test.dart (3 → 0)"], verdict.Issues);
        Assert.False(verdict.Fixable);
    }

    [Theory]
    [InlineData(null, 2)]
    [InlineData(2, null)]
    [InlineData(null, null)]
    public void Unmeasured_test_file_fails_and_is_not_fixable(int? before, int? after)
    {
        var verdict = QualityGate.Evaluate(WithTests(new TestFileCount("test/a_test.dart", before, after)));

        Assert.False(verdict.Passed);
        Assert.Equal(["Test sayısı ölçülemedi: test/a_test.dart"], verdict.Issues);
        Assert.False(verdict.Fixable);
    }

    [Fact]
    public void Unreadable_changed_path_list_fails_and_is_not_fixable()
    {
        var verdict = QualityGate.Evaluate(WithTests() with { TestFilesUnreadable = true });

        Assert.False(verdict.Passed);
        Assert.Equal([QualityGate.TestListUnreadableIssue], verdict.Issues);
        Assert.False(verdict.Fixable);
    }

    [Fact]
    public void Empty_or_missing_test_list_behaves_as_before()
    {
        var input = Clean(task: Task("- `lib/a/`\n- `test/`"), files: ["lib/a/x.dart", "test/a_test.dart"], pubspec: null);

        Assert.Equal(QualityGate.Evaluate(input).Passed, QualityGate.Evaluate(input with { TestFiles = [] }).Passed);
        Assert.True(QualityGate.Evaluate(input with { TestFiles = [] }).Passed);
        Assert.True(QualityGate.Evaluate(input).Passed);
    }

    [Fact]
    public void Test_paths_in_findings_use_forward_slashes()
    {
        var verdict = QualityGate.Evaluate(WithTests(new TestFileCount("test\\alt\\a_test.dart", 2, 1)));

        Assert.Equal(["Test azaldı: test/alt/a_test.dart (2 → 1)"], verdict.Issues);
    }

    public static TheoryData<string> MixedFixableCases => new() { "review", "blocking", "scope", "package" };

    /// <summary>Düzeltilebilir bir bulgu tek başına <c>Fix</c> verir; test azalmasıyla birlikteyken baskın kural kapıya götürür.</summary>
    private static QualityInput FixableInput(string kind) => kind switch
    {
        "review" => Clean(review: BadReview, pubspec: null),
        "blocking" => Clean(review: "## Hüküm\nHüküm: birleştirilebilir\n\n## Bulgular\n- [kritik] a:1: ad\n", pubspec: null),
        "scope" => Clean(files: ["lib/a/x.dart", "lib/b/y.dart"], pubspec: null),
        "package" => Clean(pubspec: Pubspec + "  http: ^1.0.0\n"),
        _ => throw new ArgumentOutOfRangeException(nameof(kind)),
    };

    [Theory]
    [MemberData(nameof(MixedFixableCases))]
    public void Fixable_finding_alone_opens_a_fix_round(string kind)
    {
        var verdict = QualityGate.Evaluate(FixableInput(kind) with { TestFiles = [new TestFileCount("test/a_test.dart", 2, 2)] });

        Assert.False(verdict.Passed);
        Assert.True(verdict.Fixable);
        Assert.Equal(ReviewOutcome.Fix, FixBudget.Decide(verdict, 0));
    }

    [Theory]
    [MemberData(nameof(MixedFixableCases))]
    public void Fewer_tests_dominate_a_fixable_finding_and_go_to_the_gate(string kind)
    {
        var alone = QualityGate.Evaluate(FixableInput(kind));
        var verdict = QualityGate.Evaluate(FixableInput(kind) with { TestFiles = [new TestFileCount("test/a_test.dart", 2, 1)] });

        Assert.False(verdict.Passed);
        Assert.False(verdict.Fixable);
        Assert.Equal(ReviewOutcome.Gate, FixBudget.Decide(verdict, 0));
        Assert.Equal([.. alone.Issues, "Test azaldı: test/a_test.dart (2 → 1)"], verdict.Issues);
    }

    [Theory]
    [MemberData(nameof(MixedFixableCases))]
    public void Unmeasured_tests_dominate_a_fixable_finding_and_go_to_the_gate(string kind)
    {
        var verdict = QualityGate.Evaluate(FixableInput(kind) with { TestFiles = [new TestFileCount("test/a_test.dart", 2, null)] });

        Assert.False(verdict.Fixable);
        Assert.Equal(ReviewOutcome.Gate, FixBudget.Decide(verdict, 0));
        Assert.Contains("Test sayısı ölçülemedi: test/a_test.dart", verdict.Issues);
    }

    [Theory]
    [InlineData('M', "t", "t", 1, 1)]
    [InlineData('A', null, "t", 0, 1)]
    [InlineData('D', "t", null, 1, 0)]
    [InlineData('T', "t", "t", 1, 1)]
    public void Measure_counts_both_sides_by_status(char status, string? before, string? after, int expectedBefore, int expectedAfter)
    {
        static FileRead Read(string? text) => text is null ? FileRead.Missing : FileRead.Of("test('" + text + "', () {});\n");

        var count = TestFileCount.Measure("test/a_test.dart", status, Read(before), Read(after));

        Assert.Equal(new TestFileCount("test/a_test.dart", expectedBefore, expectedAfter), count);
    }

    [Theory]
    [InlineData('M', FileReadKind.Missing, FileReadKind.Text, true, false)]
    [InlineData('M', FileReadKind.Text, FileReadKind.Missing, false, true)]
    [InlineData('A', FileReadKind.Text, FileReadKind.Missing, false, true)]
    [InlineData('D', FileReadKind.Missing, FileReadKind.Text, true, false)]
    [InlineData('M', FileReadKind.Unreadable, FileReadKind.Text, true, false)]
    [InlineData('A', FileReadKind.Unreadable, FileReadKind.Text, true, false)]
    [InlineData('D', FileReadKind.Text, FileReadKind.Unreadable, false, true)]
    [InlineData('U', FileReadKind.Text, FileReadKind.Missing, false, true)]
    public void Side_that_must_exist_but_cannot_be_read_is_unmeasured_not_zero(
        char status, FileReadKind before, FileReadKind after, bool beforeUnmeasured, bool afterUnmeasured)
    {
        static FileRead Read(FileReadKind kind) => kind switch
        {
            FileReadKind.Text => FileRead.Of("test('a', () {});\n"),
            FileReadKind.Missing => FileRead.Missing,
            _ => FileRead.Unreadable,
        };

        var count = TestFileCount.Measure("test/a_test.dart", status, Read(before), Read(after));

        Assert.Equal(beforeUnmeasured, count.Before is null);
        Assert.Equal(afterUnmeasured, count.After is null);
        Assert.False(QualityGate.Evaluate(WithTests(count)).Passed);
    }
}
