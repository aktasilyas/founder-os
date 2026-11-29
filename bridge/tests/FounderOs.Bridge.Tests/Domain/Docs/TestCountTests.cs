using FounderOs.Bridge.Domain.Docs;

namespace FounderOs.Bridge.Tests.Domain.Docs;

public sealed class TestCountTests
{
    [Fact]
    public void Empty_text_has_no_tests()
    {
        Assert.Equal(0, TestCount.Count(""));
        Assert.Equal(0, TestCount.Count("void main() {}\n"));
    }

    [Fact]
    public void Test_and_test_widgets_calls_are_counted()
    {
        const string text = "import 'package:flutter_test/flutter_test.dart';\n\nvoid main() {\n"
            + "  test('a', () {});\n  test ('b', () {});\n  testWidgets('c', (tester) async {});\n}\n";

        Assert.Equal(3, TestCount.Count(text));
    }

    [Theory]
    [InlineData("latest(1);")]
    [InlineData("mytest('a', () {});")]
    [InlineData("test_x('a');")]
    [InlineData("testWidgetsX('a');")]
    [InlineData("$test('a');")]
    [InlineData("test;")]
    public void Other_names_are_not_counted(string text)
    {
        Assert.Equal(0, TestCount.Count(text));
    }

    [Theory]
    [InlineData("test/a_test.dart", true)]
    [InlineData("test/alt/b_test.dart", true)]
    [InlineData("test\\alt\\b_test.dart", true)]
    [InlineData("Test/A_TEST.dart", true)]
    [InlineData("test/helpers.dart", false)]
    [InlineData("lib/a_test.dart", false)]
    [InlineData("integration_test/a_test.dart", false)]
    [InlineData("test_test.dart", false)]
    public void Test_files_are_dart_files_ending_in_test_under_the_test_folder(string path, bool expected)
    {
        Assert.Equal(expected, TestCount.IsTestFile(path));
    }
}
