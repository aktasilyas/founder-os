# F1-3: hedefler, telefon (Bugün ekranında "Hedefler" bölümü) — rapor

Plan: `docs/superpowers/plans/2026-11-30-f1-3-hedefler-telefon.md` (blob `af54e82`). Issue #103. Dal: `is/103-f1-3-hedefler-telefon`, taban `b3f33a7`. Uygulayan: Claude Code (Sonnet 5.5), CTO'nun başlattığı oturum (Y-011), yetki Y-017. Başlangıç: 29 Kasım 2026 23:52.

## Durum
**Bitti — İlyas'ın kabulünü bekliyor.** Dört görev bitti; PR #105 taslak. Bitiş: 30 Kasım 2026 00:05.

## Kaldığı yer
- Son biten görev: Görev 4 (teslim).
- Sıradaki görev: yok. Mimarın incelemesi bekleniyor.
- Yarım iş: yok.

## Görevler

| Görev | Durum | Commit | Test |
|---|---|---|---|
| 1 Alan ve ağ geçidi | bitti | `1c84887` | `goal_test.dart` 10 yeni, `http_team_gateway_test.dart` 9 yeni; iki dosya 64/64 yeşil |
| 2 Durum | bitti | `08eed50` | `today_notifier_test.dart` 11 yeni ("hedefler" grubu); dosya 28/28 yeşil |
| 3 Arayüz | bitti | `b363ece` | `goals_section_test.dart` 11 yeni; tüm paket 1201/1201 yeşil, format 0 değişiklik, analyze sıfır bulgu |
| 4 Teslim | bitti | (bu commit) | `mobile/` içinde `dart format --set-exit-if-changed lib test` 0 değişiklik, `flutter analyze` sıfır bulgu, `flutter test` 1201/1201 (taban 1160, 41 yeni), `flutter build apk --debug` başarılı. 390 dp ve metin ölçeği 2.0 widget testinde taşma yok. `mobile/AGENTS.md` katman, l10n ve renk denetimleri temiz. `bridge/`, `src/`, `pubspec.yaml` ve kilit değişmedi |

## Plandan sapmalar
- **404 "desteklenmiyor" yeni bir `TeamFailure` alt türü değil.** `TeamFailure` mühürlü; yeni alt tür eklemek kapsam dışı dosyalardaki tam kapsamlı `switch`'leri (`presentation/team/failure_text.dart`, `new_project_sheet.dart`, `presentation/settings/settings_providers.dart`) değiştirmeyi gerektirirdi. Bunun yerine `listGoals()` `Future<List<Goal>?>` döner; `null` = köprü ucu tanımıyor (`404`, gövdeden bağımsız). Yalnız okuma ucunda böyledir; `addGoal` ve `archiveGoal` `404`'ü olağan eşlemeden geçirir (`Rejected` ya da `Unexpected('404')`). `team_errors.dart` değişmedi.
- **Çözümleme `goal.dart` içinde.** `team_decoding.dart`'ın yardımcıları özel olduğu için hedef çözümlemesi aynı kurallarla (`FormatException`, bilinmeyen enum `unknown`) yeni dosyada yazıldı.

- **Görev 2: hedef durumu `TodayState.goals` (`GoalsState`).** Hedefler projelerle aynı anda okunur; okuma hiçbir zaman atmaz, hatası `GoalsState.failure`'a yazılır ve projeleri düşürmez. Arka plan yoklamasında geçici hata yüklü listeyi korur (projelerle aynı kural). Ekleme ve arşivden sonra `refresh(background: true)` ile liste (projelerle birlikte) yeniden okunur; böylece uçuştaki okumayla yarış olmaz.
- **Görev 3: bölümün yeri.** Bölüm "Senden beklenen" kartlarının ve onların altındaki başlıksız aktif proje kartlarının ardından, ekranın sonundadır. Araya girseydi aktif proje kartları "Hedefler" başlığının altında kalıp hedefmiş gibi okunurdu.
- **Görev 3: biçim.** Başlık `_SectionTitle` (sayı etiketi = etkin hedef sayısı) `today_screen.dart` içinde; kart `DetailCard` (`pending_decision_card.dart` ile aynı köşe ve iç boşluk). Ufuk alt başlığı `label`, hedef satırı `bodySmall`, "Tamamlandı" metin düğmesi (48×48 dp, semantik etiket "<başlık> hedefini tamamlandı olarak işaretle"), altta ikincil "Hedef ekle" düğmesi. Alt sayfa `new_project_sheet.dart` düzeninde; ufuk seçimi `importance_selector.dart` kutularının biçimiyle iki satırda ikişer seçenek (metin ölçeği 2.0'da taşmasın diye), varsayılan "Bu hafta". Yeni renk, yazı stili ya da tema sabiti eklenmedi.
- **Görev 3: hatalar.** Ekleme hatası (409 ve 400'de köprünün iletisi) alanın altında, alt sayfa açık kalır. Arşiv hatası ve hedef okuma hatası kartın içinde tek satırdır; metin `presentation/team/failure_text.dart` `actionFailureText` ile (değiştirilmeden) üretilir. Eski köprüde (404) kart ve başlık hiç çizilmez.
- **Sahte ağ geçidinin varsayılanı "desteklenmiyor".** `FakeTeamGateway.goals` varsayılan null'dır; böylece hedeften habersiz eski ekran testleri ve D1 golden görüntüleri değişmez.

## Sorunlar
- Yok.

## Ertelenen bulgular
- Yok.

## İlyas'tan beklenen
- Yok (kabul şartı değil; birleştikten sonra isteğe bağlı telefonda bir bakış).

## Mimara sorular
- `mobile/AGENTS.md` §14.6 ("Figma'da çizilmemiş ekrana kod yazılmaz"): Hedefler bölümü ve alt sayfası Figma'da yok; plan bunları açıkça istediği için mevcut bileşenlerden türetildi. Görünüm itirazı planın dediği gibi ayrı küçük işle düzeltilebilir.
