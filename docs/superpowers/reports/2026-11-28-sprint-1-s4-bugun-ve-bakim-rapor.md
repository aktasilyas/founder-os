# SPRINT-1 / S4 raporu: Bugün ekranı K5 düzeltmeleri ve bakım

Plan: `docs/superpowers/plans/2026-11-28-sprint-1-s4-bugun-ve-bakim.md` · Issue #38 · Dal `is/38-s4-bugun-ve-bakim`

## Durum
Sürüyor.

## Kaldığı yer
- Son biten görev: Görev 2 (A38 madde 3 ve 4).
- Sıradaki görev: Görev 3 (kendiliğinden birleştirmede yenileme).
- Yarım iş: yok.

## Görevler
- **Görev 1 (plan kapısı):** `pendingSentence` plan kapısını önce denetler (`isPlanGate`, sonra `isMergeGate`); plan kapısında cümle "Mimar · Planı yazdı" (`teamDotPair` + `activityPlanFinished`), kapsam özetinden öneri aranmaz. Durum satırında başlık "Mimar kararını bekliyor", alt yazı "<ad> · Plan kararı". Ofis dört masalı kaldı. Yeni testler: `today_screen_test.dart` "plan kapısı: …" (ekran) ve "plan kapısı cümlesi: …" (yalnız özetle, kapı adı yokken, kapsam ve birleştirme cümleleri eskisi gibi). Denetimler: biçim, analiz (0 bulgu), `flutter test` 1043/1043 yeşil.
- **Görev 2 (A38 madde 3–4):** Kartta göreli zaman cümleden ayrı satır (`chip` 11/14, `textMuted`, ağırlık 400); cümle yeni `pendingTime` yardımcısından ayrı kuruluyor, `pendingWithTime` artık kullanılmıyor (anahtar `app_tr.arb`'de kaldı). Durum satırında etkinlik yokken (köprü ya da ajan) alt yazı "<ad> · <aşama adı>" (`stageName`, koşan işin aşaması). Sözleşmesi değişen mevcut testler güncellendi: "karar bekleniyor: …" ve "öneri okunamazsa …" artık cümle ile zamanı ayrı arıyor; plan kapısı testleri tam eşleşmeye çevrildi. Yeni testler: "doğrulama olaysız koşarken alt yazıda aşamanın adı", "ajanın henüz olayı yokken alt yazıda aşamanın adı". 320 dp ve metin ölçeği 2.0 testi yeşil. Yeniden üretilen golden'lar: `D1.png`, `D1-karar-bekliyor.png`, `D1-320dp.png` (başka görüntü değişmedi). Denetimler: biçim, analiz 0 bulgu, `flutter test` 1045/1045.

## Plandan sapmalar
- Yok.

## Sorunlar
- Görev 1 sırasında oturumun modeli kurucunun talimatıyla değişti; tur durdurulup CTO'nun "sürdür" iletisiyle sürdü. İş kaybı yok.

## Ertelenen bulgular
- Yok.

## İlyas'tan beklenen
- Yok (S5 telefon kabulü ayrı paket).

## Mimara sorular
- Yok.
