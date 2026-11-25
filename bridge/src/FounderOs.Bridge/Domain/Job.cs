namespace FounderOs.Bridge.Domain;

public enum JobStatus { Queued, Running, WaitingGate, Approved, Rejected, Revised, Failed, Cancelled, Done }

public enum Stage { Research, Scope, Plan, Spec, Develop, Verify, Review, Merge }

/// <summary>İşin neden açıldığı: ilk koşu, doğrulama ya da inceleme düzeltmesi, kullanıcı düzeltmesi, kapıdaki "düzelt".</summary>
public enum JobReason { Initial, VerifyFix, ReviewFix, UserFix, Revise }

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
    DateTimeOffset UpdatedAt,
    int? FeatureSeq = null,
    JobReason Reason = JobReason.Initial,
    string? Note = null,
    string? Branch = null,
    string? Model = null,
    RunUsage? Usage = null,
    QualityVerdict? Quality = null);
