namespace FounderOs.Bridge.Domain;

public enum FeatureKind { Feature, Fix, Request }

public enum FeatureState { Pending, Active, Merged, Dropped }

/// <summary>Yol haritası maddesi. Durumu saklanmaz; işlerinden türetilir (<see cref="Features.StateOf"/>).</summary>
public sealed record Feature(
    string ProjectId,
    int Seq,
    FeatureKind Kind,
    string Title,
    string Summary,
    int? RefSeq,
    DateTimeOffset CreatedAt,
    DateTimeOffset? DroppedAt);

public static class Features
{
    /// <summary>
    /// Dropped: <c>DroppedAt</c> dolu. Merged: <c>FeatureSeq == Seq</c> olan Merge+Done iş var. Active: <c>FeatureSeq == Seq</c> olan iş var.
    /// Yoksa Pending. Yalnız maddenin kendi projesinin işleri sayılır.
    /// </summary>
    public static FeatureState StateOf(Feature f, IReadOnlyList<Job> jobs)
    {
        if (f.DroppedAt is not null)
        {
            return FeatureState.Dropped;
        }
        var own = jobs.Where(j => j.ProjectId == f.ProjectId && j.FeatureSeq == f.Seq).ToList();
        if (own.Any(j => j.Stage == Stage.Merge && j.Status == JobStatus.Done))
        {
            return FeatureState.Merged;
        }
        return own.Count > 0 ? FeatureState.Active : FeatureState.Pending;
    }

    /// <summary>İlk Pending madde: önce Fix'ler (Seq artan), sonra diğerleri (Seq artan).</summary>
    public static Feature? NextPending(IReadOnlyList<Feature> features, IReadOnlyList<Job> jobs) =>
        features
            .Where(f => StateOf(f, jobs) == FeatureState.Pending)
            .OrderBy(f => f.Kind == FeatureKind.Fix ? 0 : 1)
            .ThenBy(f => f.Seq)
            .FirstOrDefault();

    /// <summary>Maddenin çıktı klasörü, ör. <c>cikti/ozellikler/03-not-silme</c>.</summary>
    public static string Folder(Feature f) => $"cikti/ozellikler/{f.Seq:00}-{Slug.Of(f.Title)}";
}
