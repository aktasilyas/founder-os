namespace FounderOs.Bridge.Domain;

public enum JobStatus { Queued, Running, WaitingGate, Approved, Rejected, Failed, Cancelled }

public enum Stage { Research }

public sealed record Job(
    Guid Id,
    string ProjectId,
    Stage Stage,
    string Input,
    JobStatus Status,
    string? SessionId,
    string? Result,
    string? Error,
    string? DecisionNote,
    DateTimeOffset CreatedAt,
    DateTimeOffset UpdatedAt);
