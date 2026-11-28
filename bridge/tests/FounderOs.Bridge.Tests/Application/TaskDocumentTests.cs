using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Tests.Application;

public class TaskDocumentTests
{
    private const string Doc = "# Görev: Not silme\n\n## Amaç\nx\n\n## Kabul ölçütleri\n1. a\n\n## Notlar\nYok\n";

    [Fact]
    public void One_sentence_preamble_is_dropped()
    {
        Assert.Equal(Doc, TaskDocument.Extract("Gerekli dosyaları okudum; görev tanımı aşağıda.\n\n" + Doc));
    }

    [Fact]
    public void Several_paragraph_preamble_is_dropped()
    {
        var preamble = "Dosyaları okudum.\n\nİnceleme raporunda iki bulgu var.\nİkisini de notlara aldım.\n\n";
        Assert.Equal(Doc, TaskDocument.Extract(preamble + Doc));
    }

    [Fact]
    public void Document_without_heading_is_rejected()
    {
        Assert.Null(TaskDocument.Extract("Görev tanımı:\n\n## Amaç\nx\n\n## Kabul ölçütleri\n1. a\n"));
    }

    [Fact]
    public void Two_headings_are_rejected()
    {
        Assert.Null(TaskDocument.Extract(Doc + "\n" + Doc));
        Assert.Null(TaskDocument.Extract("Giriş.\n" + Doc + "\n# Görev: İkinci\n"));
    }

    [Theory]
    [InlineData("```")]
    [InlineData("~~~")]
    [InlineData("```markdown")]
    public void Heading_only_inside_a_fence_is_rejected(string fence)
    {
        Assert.Null(TaskDocument.Extract($"Taslak:\n{fence}\n{Doc}{fence}\n"));
    }

    [Fact]
    public void Unclosed_fence_hides_the_heading()
    {
        Assert.Null(TaskDocument.Extract("Taslak:\n```\n" + Doc));
    }

    [Fact]
    public void Heading_outside_a_fence_is_taken_when_another_is_inside()
    {
        var text = "Örnek:\n```\n# Görev: örnek\n```\n" + Doc;
        Assert.Equal(Doc, TaskDocument.Extract(text));
    }

    [Fact]
    public void Fence_closes_only_with_its_own_marker()
    {
        // `~~~` ile açılan çit ``` ile kapanmaz: içindeki başlık hâlâ çit içindedir.
        Assert.Null(TaskDocument.Extract("~~~\n```\n" + Doc + "~~~\n"));
    }

    [Fact]
    public void Heading_in_the_middle_of_a_line_is_rejected()
    {
        Assert.Null(TaskDocument.Extract("Başlık şu: # Görev: Not silme\n\n## Kabul ölçütleri\n1. a\n"));
        Assert.Null(TaskDocument.Extract("Giriş.\n  # Görev: Not silme\n\n## Kabul ölçütleri\n1. a\n"));
    }

    [Theory]
    [InlineData("# Görev: \n\n## Amaç\nx\n\n## Kabul ölçütleri\n1. a\n")]
    [InlineData("# Görev:\n\n## Amaç\nx\n\n## Kabul ölçütleri\n1. a\n")]
    [InlineData("Giriş.\n# Görev:   \n## Amaç\nx\n\n## Kabul ölçütleri\n1. a\n")]
    [InlineData("Giriş.\n# Görevler\n## Amaç\nx\n\n## Kabul ölçütleri\n1. a\n")]
    public void Heading_without_a_name_is_rejected(string text)
    {
        Assert.Null(TaskDocument.Extract(text));
    }

    [Fact]
    public void First_line_heading_with_bom_and_whitespace_is_accepted_as_before()
    {
        Assert.Equal(Doc, TaskDocument.Extract("﻿\n\n  " + Doc));
        Assert.Equal(Doc, TaskDocument.Extract(Doc));
    }

    [Fact]
    public void Closing_sentence_after_the_document_stays()
    {
        var text = "Giriş.\n" + Doc + "\nUmarım yeterlidir.\n";
        Assert.Equal(Doc + "\nUmarım yeterlidir.\n", TaskDocument.Extract(text));
    }

    // R1: çit uzunluğu ve kapanış biçimi.
    [Fact]
    public void Shorter_fence_inside_a_longer_one_does_not_close_it()
    {
        Assert.Null(TaskDocument.Extract("Örnek:\n````\n```\n# Görev: Örnek\n\n## Amaç\nx\n\n## Kabul ölçütleri\n1. a\n````\n"));
    }

    [Fact]
    public void Tilde_line_with_text_does_not_close_a_tilde_fence()
    {
        Assert.Null(TaskDocument.Extract("~~~\n~~~metin\n" + Doc + "~~~\n"));
    }

    [Fact]
    public void Fence_closes_with_a_longer_run_and_trailing_spaces()
    {
        var doc = Doc + "\n```\nkod\n````  \n";
        Assert.Equal(doc, TaskDocument.Extract("Giriş.\n" + doc));
    }

    [Fact]
    public void Well_closed_fence_with_info_string_in_the_body_is_kept()
    {
        var doc = "# Görev: Not silme\n\n## Kabul ölçütleri\n1. a\n\n## Notlar\n```dart\nvoid main() {}\n```\n\n~~~\n# Görev: örnek\n~~~\n";
        Assert.Equal(doc, TaskDocument.Extract("Gerekli dosyaları okudum; görev tanımı aşağıda.\n\n" + doc));
    }

    // R1: kapanmamış çit her yerde ret.
    [Fact]
    public void Unclosed_fence_after_the_heading_is_rejected()
    {
        Assert.Null(TaskDocument.Extract(Doc + "\n```dart\nvoid main() {}\n"));
        Assert.Null(TaskDocument.Extract("Giriş.\n" + Doc + "````\nx\n```\n"));
    }

    // R1: boş gövde ret.
    [Theory]
    [InlineData("# Görev: Örnek")]
    [InlineData("# Görev: Örnek\n")]
    [InlineData("Giriş.\n# Görev: Örnek\n\n  \n\t\n")]
    [InlineData("Giriş.\r\n# Görev: Örnek\r\n\r\n")]
    public void Heading_without_a_body_is_rejected(string text)
    {
        Assert.Null(TaskDocument.Extract(text));
    }

    [Fact]
    public void Windows_line_endings_are_handled()
    {
        var crlf = Doc.Replace("\n", "\r\n");
        Assert.Equal(crlf, TaskDocument.Extract("Giriş.\r\n\r\n" + crlf));
    }

    // P-A Görev 3: çit dışında dolu bir `## Kabul ölçütleri` bölümü zorunlu.
    [Fact]
    public void Document_without_acceptance_criteria_is_rejected()
    {
        Assert.Null(TaskDocument.Extract("Giriş.\n# Görev: Not silme\n\n## Amaç\nx\n\n## Notlar\nYok\n"));
    }

    [Fact]
    public void Acceptance_criteria_only_inside_a_fence_is_rejected()
    {
        Assert.Null(TaskDocument.Extract("# Görev: Not silme\n\n## Amaç\nx\n```markdown\n## Kabul ölçütleri\n1. a\n```\n"));
    }

    [Fact]
    public void Acceptance_criteria_only_before_the_heading_is_rejected()
    {
        Assert.Null(TaskDocument.Extract("## Kabul ölçütleri\n1. a\n\n# Görev: Not silme\n\n## Amaç\nx\n"));
    }

    [Theory]
    [InlineData("# Görev: Not silme\n\n## Kabul ölçütleri\n\n  \n## Notlar\nYok\n")]
    [InlineData("# Görev: Not silme\n\n## Amaç\nx\n\n## Kabul ölçütleri\n\n\t\n")]
    [InlineData("# Görev: Not silme\n\n## Amaç\nx\n\n## Kabul ölçütleri")]
    public void Empty_acceptance_criteria_is_rejected(string text)
    {
        Assert.Null(TaskDocument.Extract(text));
    }

    [Fact]
    public void Filled_acceptance_criteria_is_accepted()
    {
        Assert.Equal(Doc, TaskDocument.Extract("Giriş.\n" + Doc));
    }

    [Fact]
    public void Filled_acceptance_criteria_at_the_end_is_accepted()
    {
        var doc = "# Görev: Not silme\n\n## Amaç\nx\n\n## Kabul ölçütleri\n1. a";
        Assert.Equal(doc, TaskDocument.Extract(doc));
    }
}
