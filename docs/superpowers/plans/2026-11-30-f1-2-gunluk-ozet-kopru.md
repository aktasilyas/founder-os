# F1-2: günlük özet ucu, köprü tarafı (`/api/digest`, modelsiz)

Sınıf: `risk:dusuk` (salt okuma, şema yok). Yetki: `YETKILER.md` Y-017. Uygulayan: Claude Code (Sonnet 5.5). Dal: `is/<no>-f1-2-gunluk-ozet`. Rapor: `docs/superpowers/reports/2026-11-30-f1-2-gunluk-ozet-kopru-rapor.md`. **Sıra:** F1-1 birleştikten sonra başlar (hedef sayısını okur; aynı dosyalara yakın).

## Beş satır

- **Sonuç:** köprü son 24 saatin özetini tek uçtan verir: biten, kapıda bekleyen ve düşen işler, etkin proje sayısı, ufka göre etkin hedef sayısı ve bunlardan üretilmiş kısa Türkçe satırlar. Model kullanılmaz (revizyon kararları §8: özet metninde model sonraki dilim).
- **Neden:** "Günlük plan ve özet" F1'in ilk dilimi; telefondaki Bugün ekranının yönetim paneline dönmesinin temeli.
- **En küçük kanıt:** saf `DigestBuilder` tablo güdümlü testleri ve uç testi yeşil.
- **Maliyet:** tek oturum, 30–45 dk. Kurucu yükü: yok.
- **Dur:** mevcut bir yanıt ya da tablo değişmek zorunda kalırsa.

## Sözleşme

`GET /api/digest` → `200 {"since": long, "until": long, "done": int, "waitingGate": int, "failed": int, "activeProjects": int, "goals": {"day": int, "week": int, "month": int, "quarter": int}, "lines": [string]}`. Zamanlar Unix ms (UTC), `until` = `IClock` şimdi, `since` = 24 saat önce. Sayımlar: `done` ve `failed`, durumu pencere içinde bu değere geçen işler; `waitingGate`, şu an kapıda bekleyen işler; `activeProjects`, arşivlenmemiş ve durdurulmamış projeler (mevcut etkin proje tanımı, `ProjectLimits`). `lines` en çok 5 satır, sabit sıra ve sabit metin kalıpları (`ApiMessages` ya da yeni `DigestText`); sıfır olan kalem satır üretmez; hepsi sıfırsa tek satır "Son 24 saatte hareket yok." Belirteç ister.

## Kapsam

Değişir: yeni `Domain/DigestBuilder.cs` (saf: girdi sayımlar ve şimdi, çıktı DTO), mağazada gerekli salt okuma sorguları (`IJobStore` ya da `IGoalStore`'a yöntem), yeni `Api/DigestEndpoints.cs`, `Contracts.cs`, `Program.cs` (eşleme), testler, rapor. Dokunulmaz: şema, mevcut uçlar, `mobile/**`, yönetim dosyaları.

## Görevler

- [ ] Görev 1: `DigestBuilder` ve tablo güdümlü testler (hepsi sıfır, tek kalem, hepsi dolu, satır sırası, 5 satır sınırı).
- [ ] Görev 2: sorgular ve uç; pencere sınırı testleri (24 saat öncesindeki geçiş sayılmaz), belirteçsiz 401.
- [ ] Görev 3: dört denetim (`restore --locked-mode`, `format --verify-no-changes`, `build -warnaserror`, `test`), test sayısı önce ve sonra, taslak PR, dur.

## Kabul

Mimar farkı okur, denetimleri koşar. `risk:dusuk`: denetçi ACCEPT'i aranmaz. Birleştirme Y-019.
