# F1-3: hedefler, telefon (Bugün ekranında "Hedefler" bölümü) — rapor

Plan: `docs/superpowers/plans/2026-11-30-f1-3-hedefler-telefon.md` (blob `af54e82`). Issue #103. Dal: `is/103-f1-3-hedefler-telefon`, taban `b3f33a7`. Uygulayan: Claude Code (Sonnet 5.5), CTO'nun başlattığı oturum (Y-011), yetki Y-017. Başlangıç: 29 Kasım 2026 23:52.

## Durum
Sürüyor.

## Kaldığı yer
- Son biten görev: Görev 2 (durum).
- Sıradaki görev: Görev 3 (arayüz).
- Yarım iş: yok.

## Görevler

| Görev | Durum | Commit | Test |
|---|---|---|---|
| 1 Alan ve ağ geçidi | bitti | `1c84887` | `goal_test.dart` 11 yeni, `http_team_gateway_test.dart` 9 yeni; iki dosya 64/64 yeşil |
| 2 Durum | bitti | (bu commit) | `today_notifier_test.dart` 11 yeni ("hedefler" grubu); dosya 28/28 yeşil |

## Plandan sapmalar
- **404 "desteklenmiyor" yeni bir `TeamFailure` alt türü değil.** `TeamFailure` mühürlü; yeni alt tür eklemek kapsam dışı dosyalardaki tam kapsamlı `switch`'leri (`presentation/team/failure_text.dart`, `new_project_sheet.dart`, `presentation/settings/settings_providers.dart`) değiştirmeyi gerektirirdi. Bunun yerine `listGoals()` `Future<List<Goal>?>` döner; `null` = köprü ucu tanımıyor (`404`, gövdeden bağımsız). Yalnız okuma ucunda böyledir; `addGoal` ve `archiveGoal` `404`'ü olağan eşlemeden geçirir (`Rejected` ya da `Unexpected('404')`). `team_errors.dart` değişmedi.
- **Çözümleme `goal.dart` içinde.** `team_decoding.dart`'ın yardımcıları özel olduğu için hedef çözümlemesi aynı kurallarla (`FormatException`, bilinmeyen enum `unknown`) yeni dosyada yazıldı.

- **Görev 2: hedef durumu `TodayState.goals` (`GoalsState`).** Hedefler projelerle aynı anda okunur; okuma hiçbir zaman atmaz, hatası `GoalsState.failure`'a yazılır ve projeleri düşürmez. Arka plan yoklamasında geçici hata yüklü listeyi korur (projelerle aynı kural). Ekleme ve arşivden sonra `refresh(background: true)` ile liste (projelerle birlikte) yeniden okunur; böylece uçuştaki okumayla yarış olmaz.

## Sorunlar
- Yok.

## Ertelenen bulgular
- Yok.

## İlyas'tan beklenen
- Yok (kabul şartı değil; birleştikten sonra isteğe bağlı telefonda bir bakış).

## Mimara sorular
- Yok.
