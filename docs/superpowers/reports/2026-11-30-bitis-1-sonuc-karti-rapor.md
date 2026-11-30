# BİTİŞ-1: biten projede sonuç kartı (telefon) — rapor

Plan: `docs/superpowers/plans/2026-11-30-bitis-1-sonuc-karti.md` (blob `27f8506`). Issue #146. Dal `is/146-bitis-1`, taban `7ad9a66`. Uygulayan: Claude Code (Sonnet 5.5). Denetçinin issue gövdesindeki bağlayıcı notu plandaki kart metninin yerine geçer.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (önce mimar incelemesi; Y-019).

## Kaldığı yer

- Son biten: Görev 3 (teslim). Görev 1 `48f0861`, Görev 2 `f783e93`.
- Sıradaki: yok; taslak PR #149 mimar incelemesinde.
- Yarım iş: yok.

## Test sayısı

- Başlangıç (`7ad9a66`): 1299 geçti (Görev 1 sonrası sayıdan yeni 7 test çıkarılarak).
- Görev 1 sonrası (`48f0861`): 1306 geçti.
- Görev 2 sonrası (`f783e93`): 1314 geçti; `flutter analyze` sıfır bulgu; `dart format` temiz.
- Görev 3 (teslim): `dart format --set-exit-if-changed lib test` temiz, `flutter analyze` sıfır bulgu, `flutter test` 1314 geçti (önce 1299, +15), `flutter build apk --debug` başarılı. Cihaz ve köprü çalıştırılmadı.

## Plandan sapmalar

- `stoppedReason` yeni dosyada: `mobile/lib/domain/team/stopped_reason.dart` (plan "yeni ya da var olan" diyor). İnceleme işi (`review`) ret de birleştirme kapısı sayılır: köprüde birleştirme kapısında bekleyen iş inceleme işidir (`isMergeGate`).
- Test yardımcısı `job()`'a isteğe bağlı `decisionNote` eklendi (`mobile/test/support/team_details.dart`).
- Kart metni denetçinin bağlayıcı notuna göre: birleşmiş başlık "Geliştirme tamamlandı", gövde "Son iş ana dala birleştirildi. Kod bilgisayarındaki proje kökünde, `{projectId}` klasöründe." Durdurulmuşta son satır yalnız yönlendirme: "Projeyi kaldırınca aynı fikirden yeni proje açabilirsin." (plandaki "sürdürülemez" cümlesi yok). Ret notu `Text` ile düz metin; boş ya da yalnız boşluksa satır yok.
- Kapı metinleri: "Kapsam kararında reddettin." / "Plan kararında reddettin." / "Birleştirme kararında reddettin." / genel "Proje durduruldu."
- `projectStop` kapı çubuğunda (plan ve birleştirme kapısının ret bağlantısı) hâlâ kullanıldığı için arb'den silinmedi; yalnız açıklaması güncellendi. Başarısız projedeki düğme `l.projectArchive`, davranış `_archive` aynen (onay sorusu korunur, klasör silinmez).
- Durdurulmuş projede kartın başlığı `l.teamPhaseStopped` olduğundan iki var olan testte "Durduruldu" metni artık iki kez (etiket ve kart) bulunur; beklenti buna göre güncellendi.
- Golden'lar yenilendi (yalnız `mobile/test/goldens/`): `D3-birlestirildi.png` ve `D3-durduruldu.png` (sonuç kartı eklendi), `D6.png` ve `D6-yol-haritasi.png` (düğme etiketi "Projeyi kaldır"). Dördü de gözle denetlendi.
- Kartın Figma'da çizimi yok; var olan `DetailCard` kalıbından ve tema sabitlerinden türetildi (birleşmişte `statusGo` zemini, durdurulmuşta beyaz kart).

## Sorunlar

Yok.

## Ertelenen bulgular

- `mobile/lib/presentation/team/widgets/failure_card.dart:23` belge yorumu hâlâ "Projeyi durdur" diyor; dosya kapsam dışında olduğu için değiştirilmedi (yalnız yorum, davranış yok).
- Görev 1 commit iletisi Türkçe özetle yazıldı; `mobile/AGENTS.md` §12 İngilizce özet ister. Push edildiği için yeniden yazılmadı (force push yok); sonraki commit'ler İngilizce.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
