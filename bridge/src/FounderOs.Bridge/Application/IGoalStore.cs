using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Application;

public interface IGoalStore
{
    /// <summary>Arşivlenmemiş hedefler; sıra: ufuk (gün, hafta, ay, üç ay), sonra oluşturulma zamanı artan.</summary>
    Task<IReadOnlyList<Goal>> ListActiveAsync(CancellationToken ct);

    /// <summary>
    /// Hedefi ekler. Ufuktaki etkin hedef sayısı <see cref="Goals.MaxActivePerHorizon"/>'a ulaştıysa eklemez ve <c>null</c> döner.
    /// Sayım ve ekleme tek transaction'dadır: eşzamanlı eklemeler sınırı geçemez. Başlık önceden doğrulanmış olmalıdır.
    /// </summary>
    Task<Goal?> AddAsync(string title, GoalHorizon horizon, CancellationToken ct);

    /// <summary>Hedefi arşivler; zaten arşivliyse ilk arşiv zamanı korunur. Hedef yoksa <c>null</c>.</summary>
    Task<Goal?> ArchiveAsync(Guid id, CancellationToken ct);
}
