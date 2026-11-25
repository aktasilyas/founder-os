namespace FounderOs.Bridge.Application;

/// <summary>Ajanın koşu modelini <see cref="BridgeOptions.Models"/> içinden verir; takma ad çağrı yerlerinde yazılmaz.</summary>
public sealed class ModelPolicy(BridgeOptions options)
{
    /// <summary>Sözlükte olmayan ajan için null: `--model` bayrağı yazılmaz.</summary>
    public string? For(string agent) => options.Models.TryGetValue(agent, out var model) ? model : null;
}
