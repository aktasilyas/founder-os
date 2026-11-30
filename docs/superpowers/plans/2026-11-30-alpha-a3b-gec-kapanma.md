# ALPHA-A3b: alt sayfalarda geç kapanma koruması (telefon)

| | |
|---|---|
| Sınıf | `risk:orta`: yalnız sunum katmanı; veri, şema ve paket değişmez |
| Yetki | `YETKILER.md` Y-017, Y-028 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/<no>-alpha-a3b` |
| Rapor | `docs/superpowers/reports/2026-11-30-alpha-a3b-gec-kapanma-rapor.md` |
| Kaynak | A3'ün ertelenen bulgusu (#155, R1 yorum 7289859944; Codex CTO 7289837697) |
| Bağımlılık | yok; Claude yazan yeri sırayla (A4, B1 ile aynı anda değil) |

## Beş satır

- **Sonuç:** Kayıt sürerken kapatılan bir alt sayfa, işlem geç bitince alttaki ekranı kapatmaz ve kapanmakta olan sayfaya `setState` yapmaz.
- **Neden:** A3 R1'de `evidence_sheet.dart`'ta düzeltilen kalıp üç sayfada daha var: `await` sonrasında yalnız `mounted` denetlenip `Navigator.pop()` çağrılıyor. Kapanış animasyonundaki sayfa hâlâ `mounted` sayılır; `pop` o zaman alttaki rotayı kapatır.
- **En küçük kanıt:** her sayfa için `Completer` ile geç biten bir test önce kırmızı, sonra yeşil; mevcut testler değişmeden geçer.
- **Maliyet:** tek oturum, tahmin 30–45 dk. Kurucu yükü yok.
- **Kapsam dışı:** kalıbı ortak bir yardımcıya taşımak (üç yer, ayrı karar), metin ve görünüm değişikliği.

## Sözleşme

A3 R1'deki kural (`evidence_sheet.dart`, `_routeIsCurrent`) aynen uygulanır:

1. `await`'ten sonraki her gezinme (`pop`, `GoRouter.go`, `openImportedIdea`) yalnız `mounted && ModalRoute.of(context)?.isCurrent == true` iken yapılır.
2. Sayfa artık güncel değilse gezinme ve `setState` yapılmaz. Kalıcı yan etki (kayıt, aktarım, eşleşme) zaten olmuştur; geri alınmaz.
3. `import_sheet.dart`'ta başarı bildirimi (`showNotice`) sayfa güncel olmasa da gösterilir: veri değişti ve kurucu bunu görmelidir. Fikre yönlendirme yapılmaz.
4. İptal ya da kapat düğmesi, sayfanın kendi `_busy` durumu varsa `_busy` iken pasiftir.

Sayfalar:
- `mobile/lib/presentation/ideas/capture_sheet.dart`: başarı ve `NotFoundIssue` kolları.
- `mobile/lib/presentation/brief/import_sheet.dart`: `ImportDone` kolu, `ImportFailed` ve hata kollarındaki `setState`.
- `mobile/lib/presentation/settings/pair_sheet.dart`: `paired` kolu ve hata kolundaki `setState`.

## Kapsam

**Değişir:** yukarıdaki üç dosya, `mobile/test/**`, rapor.

**Dokunulmaz:** öteki `lib` dosyaları, `app_tr.arb`, `pubspec.yaml`, goldens (değişirse raporda tek tek sayılır), `bridge/**`, `src/**`.

## Görevler

- [ ] **Görev 1: testler (önce, kırmızı görülür).** Her sayfa için `Completer` ile bekleyen sahte bağımlılık. Sıra: alttaki ekran açılır → sayfa açılır → işlem başlar → sayfa geri ya da `Navigator.pop` ile kapatılır → `Completer` tamamlanır → `pumpAndSettle`. Alttaki ekran yerinde kalır ve istisna çıkmaz. Başarı ve hata kolları ayrı test. `import_sheet` için bildirimin göründüğü de sınanır. `_busy` iken İptal pasif.
- [ ] **Görev 2: düzeltme.** Sözleşme 1–4.
- [ ] **Görev 3: teslim.** `mobile` klasöründe `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test` (sayı önce ve sonra), `flutter build apk --debug`.

## Kurallar

- Kök `AGENTS.md`, `mobile/AGENTS.md` ve `docs/flutter/KURALLAR.md` geçerlidir.
- Cihaz ve köprü çalıştırılmaz.

## Kabul

- Mimar farkı okur, düzeltmeyi geçici geri alıp testlerin kırmızıya düştüğünü kendi kopyasında görür ve tam testi koşar.
- Codex CTO karşı kontrol eder (Y-028 a).
- `risk:orta`: aynı SHA için denetçinin ACCEPT'i de gerekir.
