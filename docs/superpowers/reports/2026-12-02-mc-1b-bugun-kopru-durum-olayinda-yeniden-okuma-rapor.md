# MC-1b raporu: Bugün ekranı köprünün iş durum olayında yeniden okur

Plan: `docs/superpowers/plans/2026-12-02-mc-1b-bugun-kopru-durum-olayinda-yeniden-okuma.md` · Issue #236 · Dal `is/236-mc-1b` · Taban `main@9b73bf9`

## Durum

Bitti — İlyas'ın kabulünü bekliyor (kritik sınıf: mimar koşusu ve mutasyonu, denetçi ACCEPT'i aynı SHA'da).

## Kaldığı yer

Görev 1–3 bitti; tek commit (görev 1 kırmızı testle commit edilmedi, `mobile/AGENTS.md` §4.6). Sıradaki iş yok; taslak PR incelemede.

## Görevler

1. **Önce test.** `today_notifier_test.dart` içine "köprü iş durum olayı" grubu (F1–F4) eklendi; "ajanın durum olayı …" testinin köprü yarısının beklentisi çevrildi (artık bir kez okur), ajan yarısı aynen. `mission_control_visibility_test.dart` G3'ün ilk yarısı çevrildi. Kod değişmeden kırmızılar: F1, F3, çevrilen köprü yarısı, G3. F2 ve F4 yeşil (var olan davranış).
2. **Kod.** `TodayNotifier._onEvent`: `merge` aşamasıyla sınırlı köprü koşulu `jobMoved` oldu (köprü ajanının her `status` olayı; `ProjectDetailNotifier` ile aynı). `stageChanged`, `gate`/`result`/`error`, yineleme süzgeci, abonelik koruması ve arka plan hata koruması değişmedi. Hepsi yeşil.
3. **Teslim denetimleri** (`mobile/`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sıfır bulgu; `flutter test` **2400 geçti** (taban `main@9b73bf9`: 2396; +4 yeni test F1–F4).

## Vakalar

| # | Test | Sonuç |
|---|---|---|
| F1 | `köprü iş durum olayı F1` — `develop` aşamasında köprü `status` | `listCalls` +1, `getCalls` +1 |
| F2 | `F2` — aynı aşamada `sef` ve `bilinmeyen` `status` | Olaylar eklenir, okuma yok |
| F3 | `F3` — aynı `globalId` iki kez | Olay bir kez eklenir; liste ve ayrıntı birer kez |
| F4 | `F4` — odak `a`→`b` geçtikten sonra `a` aboneliğinin dinleyicisi doğrudan çağrılır (test içi `_TappedGateway`) | Olay eklenmez, okuma yok |
| G3 | İptal olayından 1 sn içinde | Sayaçlar artar, `(officeStuck, 'Not Defteri')`; iptal metni denetimi harf duyarsız (`RegExp('iptal', caseSensitive: false)`), "(bulgu)" ikinci yarı için kaldı |
| G1, G2, G4, G5, P1 | Değişmedi | Yeşil |

## Plandan sapmalar

- `today_notifier.dart` içinde `_onEvent` dışında bir satır: kullanılmayan `package:founder_os/domain/team/team_job.dart` içe aktarması silindi. Tek kullanıcısı kaldırılan `TeamStage.merge` idi; kalsa `flutter analyze` `unused_import` uyarısı veriyor (sıfır bulgu kuralı). Davranış etkisi yok.
- G3'ün ilk yarısında 15 sn yoklama bekleme adımı kaldırıldı: okuma artık olayla geliyor, iptal sonrası durum 1 sn içinde denetleniyor. İkinci yarının beklentisi (iptal ayırt edilmez) aynen.
- F4 için `fake_team.dart` değiştirilmedi (kapsam dışı); eski aboneliğin dinleyicisine ulaşmak için test dosyasına özel bir alt sınıf (`_TappedGateway`, `_TapStream`) yazıldı. Bu, iptal edilmiş aboneliğe olay gelmesini değil, `projectId != _subscribedId` korumasını sınar.

## Sorunlar

- İlk `dart format` koşusu `flutter_lints` paket çözümleme uyarısı verdi (worktree'de `flutter pub get` yapılmamıştı); `flutter pub get` sonrası temiz. Kod etkisi yok.

## Ertelenen bulgular

Yok (G1, G2, G4, G5 ve iptal ayrımı planda zaten ayrı dilim).

## İlyas'tan beklenen

Kabul. Gerçek köprü ve cihazda iptalin Bugün ekranında görünme süresi bu işin kanıtı değildir (sahte köprü, masaüstü test koşusu).

## Mimara sorular

Yok.
