using System.Text.Json;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Application;

public sealed record ParsedLine(
    string Agent,
    EventType Type,
    string Text,
    string? SessionId = null,
    bool IsFinal = false,
    bool IsError = false,
    string? FullResult = null,
    RunUsage? Usage = null);

/// <summary>
/// `claude -p --output-format stream-json` satırlarını olaylara çevirir. Koşu başına bir örnek;
/// alt ajan eşlemesini tutar. Hiçbir girdi istisna fırlatmaz.
/// </summary>
/// <param name="chiefAgent">Koşunun ana ajanının olaylardaki adı (aşamanın rol adı, ör. <c>arastirmaci</c>).</param>
public sealed class StreamJsonParser(string chiefAgent = StreamJsonParser.ChiefAgent)
{
    /// <summary>Varsayılan ana ajan adı (K1).</summary>
    public const string ChiefAgent = "sef";
    public const string UnknownSubagent = "alt-ajan";
    public const int MaxTextLength = 2000;
    public const int MaxToolLength = 200;
    public const string DeniedPrefix = "Reddedildi: ";

    private static readonly string[] SummaryKeys =
        ["query", "url", "pattern", "file_path", "path", "command", "description", "prompt"];

    private readonly Dictionary<string, string> _subagents = new(StringComparer.Ordinal);

    // Alt ajanın kimliği (`task_started.task_id` = sonraki satırlardaki `agent_id`) → adı.
    private readonly Dictionary<string, string> _agentIds = new(StringComparer.Ordinal);

    public int SkippedLines { get; private set; }

    public IReadOnlyList<ParsedLine> Parse(string line)
    {
        if (string.IsNullOrWhiteSpace(line))
        {
            SkippedLines++;
            return [];
        }

        try
        {
            using var doc = JsonDocument.Parse(line);
            if (doc.RootElement.ValueKind != JsonValueKind.Object)
            {
                SkippedLines++;
                return [];
            }
            return Map(doc.RootElement);
        }
        catch (JsonException)
        {
            SkippedLines++;
            return [];
        }
    }

    private List<ParsedLine> Map(JsonElement root)
    {
        var type = GetString(root, "type");
        return type switch
        {
            "system" => MapSystem(root),
            "assistant" => MapAssistant(root),
            "result" => MapResult(root),
            _ => [],
        };
    }

    public string Agent { get; } = chiefAgent;

    private List<ParsedLine> MapSystem(JsonElement root)
    {
        switch (GetString(root, "subtype"))
        {
            case "init":
                return [new ParsedLine(Agent, EventType.Status, "Koşu başladı", SessionId: GetString(root, "session_id"))];
            case "task_started":
                RememberTask(root);
                return [];
            case "permission_denied":
                // Aracın uzun İngilizce açıklaması (`message`) akışa taşınmaz; yalnız aracın adı.
                return [new ParsedLine(DeniedAgent(root), EventType.Tool, Cut(DeniedPrefix + (GetString(root, "tool_name") ?? "araç"), MaxToolLength))];
            default:
                return [];
        }
    }

    private void RememberTask(JsonElement root)
    {
        var taskId = GetString(root, "task_id");
        if (string.IsNullOrEmpty(taskId))
        {
            return;
        }
        var name = GetString(root, "subagent_type");
        if (string.IsNullOrWhiteSpace(name) && GetString(root, "tool_use_id") is { } toolUseId)
        {
            _subagents.TryGetValue(toolUseId, out name);
        }
        _agentIds[taskId] = string.IsNullOrWhiteSpace(name) ? UnknownSubagent : name;
    }

    /// <summary>`agent_id` yoksa ana ajan; varsa eşlenen alt ajan, eşleme yoksa <see cref="UnknownSubagent"/>.</summary>
    private string DeniedAgent(JsonElement root)
    {
        var agentId = GetString(root, "agent_id");
        if (string.IsNullOrEmpty(agentId))
        {
            return Agent;
        }
        return _agentIds.TryGetValue(agentId, out var name) ? name : UnknownSubagent;
    }

    private List<ParsedLine> MapAssistant(JsonElement root)
    {
        if (!root.TryGetProperty("message", out var message) || message.ValueKind != JsonValueKind.Object
            || !message.TryGetProperty("content", out var content) || content.ValueKind != JsonValueKind.Array)
        {
            return [];
        }

        var agent = ResolveAgent(root);
        var result = new List<ParsedLine>();
        foreach (var block in content.EnumerateArray())
        {
            if (block.ValueKind != JsonValueKind.Object)
            {
                continue;
            }
            switch (GetString(block, "type"))
            {
                case "text":
                    var text = GetString(block, "text");
                    if (!string.IsNullOrWhiteSpace(text))
                    {
                        result.Add(new ParsedLine(agent, EventType.Message, Cut(text, MaxTextLength)));
                    }
                    break;
                case "tool_use":
                    var name = GetString(block, "name") ?? "araç";
                    block.TryGetProperty("input", out var input);
                    RememberSubagent(block, name, input);
                    var summary = Summarize(input);
                    var toolText = summary.Length == 0 ? name : $"{name}: {summary}";
                    result.Add(new ParsedLine(agent, EventType.Tool, Cut(toolText, MaxToolLength)));
                    break;
            }
        }
        return result;
    }

    private List<ParsedLine> MapResult(JsonElement root)
    {
        if (!root.TryGetProperty("is_error", out var marker)
            || marker.ValueKind is not (JsonValueKind.True or JsonValueKind.False))
        {
            return
            [
                new ParsedLine(Agent, EventType.Error, "Sağlayıcı sonuç kaydında is_error alanı boolean olmalıdır.",
                    IsFinal: true, IsError: true),
            ];
        }

        var isError = marker.GetBoolean();
        var full = GetString(root, "result") ?? "";
        var text = full.Length == 0 ? (isError ? "Ajan hata bildirdi." : "Koşu bitti.") : Cut(full, MaxTextLength);
        return
        [
            new ParsedLine(Agent, isError ? EventType.Error : EventType.Result, text,
                SessionId: GetString(root, "session_id"), IsFinal: true, IsError: isError, FullResult: full,
                Usage: ReadUsage(root)),
        ];
    }

    /// <summary>Sonuç satırındaki ölçümler; eksik alan 0, `modelUsage` yoksa model null.</summary>
    private static RunUsage ReadUsage(JsonElement root)
    {
        var usage = root.TryGetProperty("usage", out var u) && u.ValueKind == JsonValueKind.Object ? u : default;
        string? model = null;
        var best = decimal.MinValue;
        if (root.TryGetProperty("modelUsage", out var mu) && mu.ValueKind == JsonValueKind.Object)
        {
            foreach (var entry in mu.EnumerateObject())
            {
                var cost = GetDecimal(entry.Value, "costUSD");
                if (model is null || cost > best)
                {
                    model = entry.Name;
                    best = cost;
                }
            }
        }
        return new RunUsage(model, GetLong(usage, "input_tokens"), GetLong(usage, "output_tokens"),
            GetLong(usage, "cache_read_input_tokens"), GetLong(usage, "cache_creation_input_tokens"),
            GetDecimal(root, "total_cost_usd"), GetLong(root, "duration_ms"),
            (int)Math.Clamp(GetLong(root, "num_turns"), 0, int.MaxValue));
    }

    private static long GetLong(JsonElement obj, string name) =>
        obj.ValueKind == JsonValueKind.Object && obj.TryGetProperty(name, out var v)
            && v.ValueKind == JsonValueKind.Number && v.TryGetInt64(out var n) ? n : 0;

    private static decimal GetDecimal(JsonElement obj, string name) =>
        obj.ValueKind == JsonValueKind.Object && obj.TryGetProperty(name, out var v)
            && v.ValueKind == JsonValueKind.Number && v.TryGetDecimal(out var n) ? n : 0m;

    private string ResolveAgent(JsonElement root)
    {
        var parent = GetString(root, "parent_tool_use_id");
        if (string.IsNullOrEmpty(parent))
        {
            return Agent;
        }
        var direct = GetString(root, "subagent_type");
        if (!string.IsNullOrWhiteSpace(direct))
        {
            return direct;
        }
        return _subagents.TryGetValue(parent, out var mapped) ? mapped : UnknownSubagent;
    }

    private void RememberSubagent(JsonElement block, string toolName, JsonElement input)
    {
        if (toolName is not ("Agent" or "Task"))
        {
            return;
        }
        var id = GetString(block, "id");
        if (string.IsNullOrEmpty(id))
        {
            return;
        }
        var name = input.ValueKind == JsonValueKind.Object ? GetString(input, "subagent_type") : null;
        _subagents[id] = string.IsNullOrWhiteSpace(name) ? UnknownSubagent : name;
    }

    private static string Summarize(JsonElement input)
    {
        string raw;
        if (input.ValueKind == JsonValueKind.Object)
        {
            raw = SummaryKeys.Select(k => GetString(input, k)).FirstOrDefault(v => !string.IsNullOrWhiteSpace(v))
                ?? input.GetRawText();
        }
        else if (input.ValueKind is JsonValueKind.Undefined or JsonValueKind.Null)
        {
            return "";
        }
        else
        {
            raw = input.GetRawText();
        }
        return string.Join(' ', raw.Split((char[])['\r', '\n', '\t'], StringSplitOptions.RemoveEmptyEntries)).Trim();
    }

    private static string Cut(string text, int max) => text.Length <= max ? text : string.Concat(text.AsSpan(0, max - 1), "…");

    private static string? GetString(JsonElement obj, string name) =>
        obj.TryGetProperty(name, out var v) && v.ValueKind == JsonValueKind.String ? v.GetString() : null;
}
