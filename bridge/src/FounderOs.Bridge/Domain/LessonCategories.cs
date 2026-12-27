namespace FounderOs.Bridge.Domain;

/// <summary>Kalite kapısı ya da doğrulama bulgusundan, ayrıntılarını taşımayan sabit bir ders çıkarır.</summary>
public static class LessonCategories
{
    private static readonly (string Prefix, string Lesson)[] Categories =
    [
        ("Doğrulama koşulmadı.", "Teslimden önce doğrulama komutlarının koşabildiğinden emin ol."),
        ("Doğrulama başarısız:", "Teslimden önce analiz ve test komutlarını koş."),
        ("İnceleyicinin hükmü: düzeltme gerekli.", "Teslimden önce görev tanımındaki kabul ölçütlerini tek tek denetle."),
        ("Kritik ya da önemli bulgu var:", "Teslimden önce hata yollarını ve kenar durumları test et."),
        ("Görev tanımı dışında değişen dosya:", "Yalnız görev tanımındaki dosyaları değiştir."),
        ("Onaylı olmayan paket:", "Onaylı paket listesi dışında paket ekleme."),
        ("Yeni paket İlyas'ın onayını bekliyor:", "Onaylı paket listesi dışında paket ekleme."),
        ("Test azaldı:", "Mevcut testleri silme ya da boşaltma."),
        ("Test sayısı ölçülemedi:", "Test dosyalarını derlenebilir ve sayılabilir bırak."),
    ];

    public static string? Of(string issue)
    {
        foreach (var (prefix, lesson) in Categories)
        {
            if (issue.StartsWith(prefix, StringComparison.Ordinal))
            {
                return lesson;
            }
        }
        return null;
    }
}
