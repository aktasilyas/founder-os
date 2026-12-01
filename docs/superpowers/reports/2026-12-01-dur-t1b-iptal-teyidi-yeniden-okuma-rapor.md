# DUR-T1b raporu: köprünün iş durum olayında yeniden okuma

Plan: `docs/superpowers/plans/2026-12-01-dur-t1b-iptal-teyidi-yeniden-okuma.md` (blob `ed01f03`, `main@1f07631`). Issue #215. Dal `is/215-dur-t1b`, `is/203-dur-t1a` ucundan (`6b9f814`).

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar ve denetçi ACCEPT'i aynı SHA için).

## Kaldığı yer

- Son biten görev: 3 (teslim denetimleri). Commit bu raporu taşıyan commit.
- Sıradaki görev: yok. Mimar incelemesi ve mutasyon (plan "Kabul").
- Yarım iş: yok.

## Görevler

1. **Önce test.** `project_detail_notifier_test.dart` sonuna değil, var olan "köprünün durum olayı (otomatik birleştirme)" testinin ardına E1–E3 eklendi. Değişiklikten önce hedefli koşu: E1 kırmızı, E3 kırmızı (yeniden okuma hiç olmadığı için `before + 1` tutmadı), D2 kırmızı; E2 yeşil.
2. **Koşul.** `_onEvent` içindeki `merged` (köprü + `status` + `merge` aşaması) koşulu `jobMoved` (köprü + `status`, aşamadan bağımsız) oldu; yorum güncellendi. Hedefli koşu (`project_detail_notifier_test.dart` + `stop_confirmation_test.dart`): 48/48 yeşil; `stop_confirmation_test.dart` 6/6.
3. **Teslim denetimleri** (`mobile/` içinde):
   - `dart format --set-exit-if-changed lib test`: 288 dosya, 0 değişti.
   - `flutter analyze`: No issues found.
   - `flutter test`: önce 2345 geçer, 1 kırmızı (D2); sonra **2349 geçer, 0 kırmızı** (+3 yeni vaka, D2 yeşile döndü).
   - `flutter build apk --debug`: derlendi (`mobile/AGENTS.md` §1 dördüncü denetim).
   - `git diff --quiet 6b9f814 HEAD -- mobile/test/presentation/team/stop_confirmation_test.dart`: aynı.

## Plandan sapmalar

- Görev 1 ile 2 tek commit'te: `mobile/AGENTS.md` §4.6 "kırmızı testle commit yok". Kırmızı görülme kanıtı yukarıda.

## Sorunlar

- Yok. İlk `dart format` koşusunda `package:flutter_lints` çözülemedi uyarısı (worktree'de paketler henüz çözülmemişti); `flutter test` paketleri çözdükten sonra tekrar etmedi.

## Ertelenen bulgular

- Yok.

## İlyas'tan beklenen

- Mimar ve denetçi ACCEPT'inden sonra PR'ın birleşmesi; birleşince #213 kapatılır (plan "Birleşme sırası").

## Mimara sorular

- Yok.
