namespace FounderOs.Bridge.Api;

public sealed record CreateJobRequest(string? ProjectId, string? Stage, string? Input);

public sealed record DecisionRequest(bool? Approve, string? Note);

public sealed record ErrorResponse(string Error);

public static class ApiMessages
{
    public const int MaxInputLength = 8000;
    public const string EmptyBody = "İstek gövdesi boş olamaz.";
    public const string InvalidProject = "Proje kimliği geçersiz.";
    public const string EmptyInput = "Fikir metni boş olamaz.";
    public const string InputTooLong = "Fikir metni en çok 8000 karakter olabilir.";
    public const string UnknownStage = "Bilinmeyen aşama.";
    public const string JobNotFound = "İş bulunamadı.";
    public const string MissingDecision = "Karar (approve) belirtilmeli.";
    public const string EmptyRejectionNote = "Ret gerekçesi boş olamaz.";
    public const string NotWaitingDecision = "Bu iş karar beklemiyor.";
    public const string NotCancellable = "Bu iş iptal edilemez.";
}
