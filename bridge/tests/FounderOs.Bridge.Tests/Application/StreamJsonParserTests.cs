using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

public class StreamJsonParserTests
{
    private static List<ParsedLine> ParseAll(string sample, out StreamJsonParser parser)
    {
        parser = new StreamJsonParser();
        var all = new List<ParsedLine>();
        foreach (var line in Samples.Lines(sample))
        {
            all.AddRange(parser.Parse(line));
        }
        return all;
    }

    [Fact]
    public void Basit_starts_with_status_and_ends_with_turkish_result()
    {
        var events = ParseAll("basit", out var parser);

        var first = events[0];
        Assert.Equal(EventType.Status, first.Type);
        Assert.Equal("sef", first.Agent);
        Assert.Equal("Koşu başladı", first.Text);
        Assert.False(string.IsNullOrEmpty(first.SessionId));

        var last = events[^1];
        Assert.True(last.IsFinal);
        Assert.False(last.IsError);
        Assert.Equal(EventType.Result, last.Type);
        Assert.NotNull(last.FullResult);
        Assert.Contains(last.FullResult!, c => "çğıöşüİ".Contains(c));
        Assert.Contains(events, e => e.Type == EventType.Message);
        Assert.Equal(0, parser.SkippedLines);
    }

    [Fact]
    public void Arac_has_web_tool_events_within_200_chars()
    {
        var events = ParseAll("arac", out _);

        var tools = events.Where(e => e.Type == EventType.Tool).ToList();
        Assert.Contains(tools, e => e.Text.StartsWith("WebSearch:") || e.Text.StartsWith("WebFetch:"));
        Assert.All(tools, e => Assert.True(e.Text.Length <= 200));
        Assert.All(tools, e => Assert.DoesNotContain('\n', e.Text));
    }

    [Fact]
    public void Alt_ajan_events_are_attributed_to_the_subagent()
    {
        var events = ParseAll("alt-ajan", out _);

        Assert.Contains(events, e => e.Agent != "sef");
        Assert.Contains(events, e => e.Agent == "general-purpose" && e.Type == EventType.Tool);
        Assert.Equal("sef", events.Single(e => e.IsFinal).Agent);
    }

    [Fact]
    public void Arac_subagent_tool_calls_are_attributed_to_web_fetch()
    {
        var events = ParseAll("arac", out _);

        Assert.Contains(events, e => e.Agent == "web-fetch" && e.Text.StartsWith("WebFetch:"));
    }

    [Fact]
    public void Hata_does_not_throw_and_finishes()
    {
        var events = ParseAll("hata", out _);

        Assert.Single(events, e => e.IsFinal);
    }

    [Fact]
    public void Denied_tool_in_hata_is_a_short_turkish_tool_event()
    {
        var events = ParseAll("hata", out _);

        var denied = Assert.Single(events, e => e.Text.StartsWith("Reddedildi:"));
        Assert.Equal("Reddedildi: Write", denied.Text);
        Assert.Equal(EventType.Tool, denied.Type);
        Assert.Equal("sef", denied.Agent);
        Assert.DoesNotContain(events, e => e.Text.Contains("Permission to use"));
    }

    [Fact]
    public void Denied_tool_in_subagent_is_attributed_to_the_subagent()
    {
        var events = ParseAll("alt-ajan", out _);

        var denied = events.Where(e => e.Text.StartsWith("Reddedildi:")).ToList();
        Assert.Equal(["Reddedildi: PowerShell", "Reddedildi: Bash"], denied.Select(e => e.Text));
        Assert.All(denied, e => Assert.Equal(("general-purpose", EventType.Tool), (e.Agent, e.Type)));
        Assert.DoesNotContain(events, e => e.Text.Contains("Permission to use"));
    }

    [Fact]
    public void Denied_tool_with_unknown_agent_id_is_alt_ajan()
    {
        // task_started satırı olmadan: agent_id eşlenemez.
        var lines = Samples.Lines("alt-ajan").Where(l => !l.Contains("\"task_started\"")).ToList();
        var parser = new StreamJsonParser("gelistirici");

        var denied = lines.SelectMany(parser.Parse).First(e => e.Text.StartsWith("Reddedildi:"));

        Assert.Equal(("alt-ajan", "Reddedildi: PowerShell"), (denied.Agent, denied.Text));
    }

    [Fact]
    public void Login_failure_is_a_final_error()
    {
        var events = ParseAll("giris-yok", out _);

        var last = events.Single(e => e.IsFinal);
        Assert.True(last.IsError);
        Assert.Equal(EventType.Error, last.Type);
        Assert.Contains("Failed to authenticate", last.FullResult);
    }

    [Fact]
    public void Chief_agent_name_comes_from_the_constructor_and_subagents_keep_their_names()
    {
        var parser = new StreamJsonParser("inceleyici");
        var events = Samples.Lines("alt-ajan").SelectMany(parser.Parse).ToList();

        Assert.Equal("inceleyici", events[0].Agent);
        Assert.Equal("inceleyici", events.Single(e => e.IsFinal).Agent);
        Assert.Contains(events, e => e.Agent == "general-purpose" && e.Type == EventType.Tool);
        Assert.DoesNotContain(events, e => e.Agent == "sef");
    }

    [Fact]
    public void Broken_and_empty_lines_are_skipped_and_counted()
    {
        var parser = new StreamJsonParser();

        Assert.Empty(parser.Parse("{bozuk"));
        Assert.Empty(parser.Parse(""));
        Assert.Equal(2, parser.SkippedLines);
    }

    [Fact]
    public void Malformed_result_after_valid_output_is_skipped_without_a_final_event()
    {
        var parser = new StreamJsonParser();
        var first = Assert.Single(parser.Parse("""{"type":"system","subtype":"init","session_id":"oturum-sahte"}"""));
        Assert.False(first.IsFinal);

        Assert.Empty(parser.Parse("""{"type":"result","is_error":false,"result":"""));
        Assert.Equal(1, parser.SkippedLines);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("null")]
    [InlineData("\"false\"")]
    [InlineData("0")]
    [InlineData("{\"deger\":false}")]
    [InlineData("[false]")]
    public void Invalid_result_marker_produces_only_a_redacted_final_error(string? value)
    {
        var parser = new StreamJsonParser("inceleyici");
        var marker = value is null ? "" : $",\"is_error\":{value}";
        var line = $$"""
            {
              "type":"result"{{marker}},
              "result":"sentetik ham sonuç",
              "session_id":"ham-oturum",
              "usage":{"input_tokens":31},
              "total_cost_usd":0.25
            }
            """;

        var parsed = Assert.Single(parser.Parse(line));

        Assert.Equal(new ParsedLine("inceleyici", EventType.Error,
            "Sağlayıcı sonuç kaydında is_error alanı boolean olmalıdır.", IsFinal: true, IsError: true), parsed);
        Assert.Equal(0, parser.SkippedLines);
    }

    [Fact]
    public void Unknown_type_produces_nothing_and_is_not_skipped()
    {
        var parser = new StreamJsonParser();

        Assert.Empty(parser.Parse("{\"type\":\"gelecek_tur\"}"));
        Assert.Equal(0, parser.SkippedLines);
    }

    [Theory]
    [InlineData("[1,2]")]
    [InlineData("42")]
    [InlineData("{\"type\":5}")]
    [InlineData("{\"type\":\"assistant\"}")]
    [InlineData("{\"type\":\"assistant\",\"message\":{\"content\":\"metin\"}}")]
    [InlineData("{\"type\":\"assistant\",\"message\":{\"content\":[{\"type\":\"tool_use\"}]}}")]
    [InlineData("{\"type\":\"result\"}")]
    public void Odd_shapes_never_throw(string line)
    {
        var parser = new StreamJsonParser();

        var ex = Record.Exception(() => parser.Parse(line));

        Assert.Null(ex);
    }

    [Fact]
    public void Long_text_is_cut_to_2000()
    {
        var parser = new StreamJsonParser();
        var text = new string('ş', 5000);
        var line = "{\"type\":\"assistant\",\"parent_tool_use_id\":null,\"message\":{\"content\":[{\"type\":\"text\",\"text\":\"" + text + "\"}]}}";

        var e = Assert.Single(parser.Parse(line));

        Assert.Equal(EventType.Message, e.Type);
        Assert.Equal(2000, e.Text.Length);
        Assert.EndsWith("…", e.Text);
    }

    [Fact]
    public void Subagent_without_name_falls_back_to_mapping_then_default()
    {
        var parser = new StreamJsonParser();
        parser.Parse("{\"type\":\"assistant\",\"parent_tool_use_id\":null,\"message\":{\"content\":[{\"type\":\"tool_use\",\"id\":\"t1\",\"name\":\"Agent\",\"input\":{\"subagent_type\":\"arastirmaci\",\"description\":\"d\"}}]}}");

        var mapped = Assert.Single(parser.Parse("{\"type\":\"assistant\",\"parent_tool_use_id\":\"t1\",\"message\":{\"content\":[{\"type\":\"text\",\"text\":\"merhaba\"}]}}"));
        var unknown = Assert.Single(parser.Parse("{\"type\":\"assistant\",\"parent_tool_use_id\":\"t9\",\"message\":{\"content\":[{\"type\":\"text\",\"text\":\"merhaba\"}]}}"));

        Assert.Equal("arastirmaci", mapped.Agent);
        Assert.Equal("alt-ajan", unknown.Agent);
    }

    [Fact]
    public void Result_line_carries_usage_model_and_cost()
    {
        var events = ParseAll("basit", out _);

        var usage = events[^1].Usage;
        Assert.NotNull(usage);
        Assert.Equal(new RunUsage("claude-opus-5-5", 2, 410, 17425, 20627, 0.176709m, 5036, 1), usage);
        Assert.All(events.Take(events.Count - 1), e => Assert.Null(e.Usage));
    }

    [Fact]
    public void Result_line_without_usage_fields_gives_zeros_and_no_exception()
    {
        var parser = new StreamJsonParser();

        var line = Assert.Single(parser.Parse("{\"type\":\"result\",\"is_error\":false,\"result\":\"tamam\",\"session_id\":\"s\"}"));

        Assert.Equal(new RunUsage(null, 0, 0, 0, 0, 0m, 0, 0), line.Usage);
    }

    [Fact]
    public void Result_line_with_odd_usage_types_does_not_throw()
    {
        var parser = new StreamJsonParser();

        var line = Assert.Single(parser.Parse(
            "{\"type\":\"result\",\"is_error\":false,\"result\":\"x\",\"usage\":\"yok\",\"modelUsage\":[1],\"total_cost_usd\":\"?\",\"num_turns\":null}"));

        Assert.Equal(new RunUsage(null, 0, 0, 0, 0, 0m, 0, 0), line.Usage);
    }

    [Fact]
    public void Result_line_with_partial_usage_preserves_valid_values_and_zeros_invalid_counters()
    {
        var parser = new StreamJsonParser();
        var line = Assert.Single(parser.Parse(
            """{"type":"result","is_error":false,"result":"tamam","usage":""" +
            """{"input_tokens":2147483648,"output_tokens":"73","cache_read_input_tokens":9223372036854775808}""" +
            ""","total_cost_usd":0.125,"duration_ms":1250,"num_turns":2}"""));

        Assert.True(line.IsFinal);
        Assert.Equal(new RunUsage(null, 2147483648L, 0, 0, 0, 0.125m, 1250, 2), line.Usage);
    }

    [Fact]
    public void Model_is_the_model_usage_key_with_the_largest_cost()
    {
        var parser = new StreamJsonParser();

        var line = Assert.Single(parser.Parse(
            "{\"type\":\"result\",\"is_error\":false,\"result\":\"x\",\"modelUsage\":{\"claude-haiku\":{\"costUSD\":0.01},\"claude-opus-5-5\":{\"costUSD\":0.5}}}"));

        Assert.Equal("claude-opus-5-5", line.Usage!.Model);
    }
}
