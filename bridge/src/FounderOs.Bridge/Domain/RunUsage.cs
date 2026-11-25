namespace FounderOs.Bridge.Domain;

/// <summary>Bir ajan koşusunun ölçülen kullanımı; işte JSON olarak saklanır.</summary>
public sealed record RunUsage(
    string? Model,
    long InputTokens,
    long OutputTokens,
    long CacheReadTokens,
    long CacheWriteTokens,
    decimal CostUsd,
    long DurationMs,
    int Turns);
