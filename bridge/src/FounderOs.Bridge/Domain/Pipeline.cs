namespace FounderOs.Bridge.Domain;

/// <summary>Aşama zinciri: bir işin aşaması ve durumu sıradaki aşamayı belirler.</summary>
public static class Pipeline
{
    /// <summary>Research+Done→Scope; Scope+Approved→Develop; Develop+Done→Verify; Verify+Done→Review; Review+Approved→Merge; diğer her şey null.</summary>
    public static Stage? Next(Stage stage, JobStatus status) => (stage, status) switch
    {
        (Stage.Research, JobStatus.Done) => Stage.Scope,
        (Stage.Scope, JobStatus.Approved) => Stage.Develop,
        (Stage.Develop, JobStatus.Done) => Stage.Verify,
        (Stage.Verify, JobStatus.Done) => Stage.Review,
        (Stage.Review, JobStatus.Approved) => Stage.Merge,
        _ => null,
    };
}
