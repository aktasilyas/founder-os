# F1-3: hedefler, telefon tarafı (Bugün ekranında "Hedefler" bölümü)

Sınıf: `risk:dusuk`. Yetki: `YETKILER.md` Y-017. Uygulayan: Claude Code (Sonnet 5.5), tek oturum, kendi worktree'si. Dal: `is/<no>-f1-3-hedefler-telefon`. Rapor: `docs/superpowers/reports/2026-11-30-f1-3-hedefler-telefon-rapor.md`. F1-1 ile **aynı anda** yürür; köprüye değil, F1-1 planındaki sözleşmeye göre yazılır.

## Beş satır

- **Sonuç:** Bugün ekranında, "Senden beklenen" bölümünün altında "Hedefler" bölümü: ufka göre gruplu etkin hedefler, "Hedef ekle" alt sayfası, hedefi "Tamamlandı" ile arşivleme.
- **Neden:** F1'in ilk dilimi; kurucunun yönü telefondan vermesi.
- **En küçük kanıt:** ağ geçidi, notifier ve widget testleri yeşil; köprü eskiyse (uç 404) bölüm görünmez, ekranın geri kalanı bozulmaz.
- **Maliyet:** tek oturum, tahmin 60–90 dk. Kurucu yükü: telefonda bir bakış (birleştikten sonra, isteğe bağlı).
- **Dur:** sözleşmede eksik ya da çelişkili bir alan bulunursa tahmin etme; dur ve rapora yaz.

## Sözleşme

`docs/superpowers/plans/2026-11-30-f1-1-hedef-kaydi-kopru.md` "Sözleşme" bölümü, birebir. Ufuk etiketleri: `day` "Bugün", `week` "Bu hafta", `month` "Bu ay", `quarter` "Üç ay". 409 ve 400 iletileri köprüden geldiği gibi gösterilir.

## Kapsam

Değişir: `mobile/lib/domain/team/` (yeni `goal.dart`: model ve ufuk enum'u, çözümleme `team_decoding.dart` düzeninde), `mobile/lib/domain/team/team_gateway.dart` (üç yöntem: `listGoals`, `addGoal`, `archiveGoal`), `mobile/lib/data/team/http_team_gateway.dart`, `mobile/lib/presentation/today/` (notifier durumu, yeni `widgets/goals_section.dart`, yeni `goal_add_sheet.dart`, `today_screen.dart` içine bölümün yerleşimi), `mobile/lib/l10n/app_tr.arb` ve üretilen `app_localizations*.dart`, testleri (`mobile/test/**`; sahte ağ geçitleri yeni yöntemleri alır), rapor.

Dokunulmaz: `bridge/**`, `src/**`, `mobile/pubspec.yaml` ve kilit (yeni paket yok), veritabanı şeması (hedefler telefonda saklanmaz), öteki ekranlar.

## Görevler

- [ ] **Görev 1, alan ve ağ geçidi:** model, çözümleme ve üç HTTP çağrısı. Hata eşlemesi mevcut `team_errors.dart` düzeninde: 404 "desteklenmiyor" (bölümü gizler), 400 ve 409 iletisi kullanıcıya. Testler: çözümleme (eksik alan, bilinmeyen ufuk), her çağrının yöntemi, yolu ve gövdesi, hata eşlemesi.
- [ ] **Görev 2, durum:** `TodayNotifier` hedefleri projelerle birlikte okur. Hedef okuması düşerse projeler yine görünür. Ekleme ve arşivden sonra liste yeniden okunur. Testler: sahte ağ geçidiyle başarı, desteklenmiyor, hata.
- [ ] **Görev 3, arayüz:** bölüm mevcut kart ve başlık bileşenleriyle (`_SectionTitle`, `pending_decision_card.dart` düzeni), renk, aralık ve yazı tipi `presentation/theme/` sabitlerinden. Boş durum: "Henüz hedef yok" ve "Hedef ekle". Alt sayfa: başlık alanı (120 karakter sınırı), ufuk seçimi (dört seçenek), "Ekle"; gönderilirken düğme pasif. Arşiv: hedef satırında "Tamamlandı" eylemi, onay sorusu yok. Bütün metinler `app_tr.arb`'de. Erişilebilirlik: dokunma alanı en az 48 dp, semantik etiketler. Testler: liste gruplaması ve sırası, boş durum, ekleme akışı, 409 iletisi, arşiv, 404'te bölümün görünmemesi.
- [ ] **Görev 4, teslim:** `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`, `flutter build apk --debug`. Test sayısı önce ve sonra rapora (taban 1160). 390 px genişlikte widget testinde taşma yok. Taslak PR; issue'ya tek satır; dur.

## Global Constraints

Kök `AGENTS.md` protokolü ve `docs/flutter/KURALLAR.md`. Cihaz ve köprü çalıştırılmaz. Yeni paket yok. En çok bir düzeltme turu. Başlangıç ve bitiş saati rapora.

## Kabul

Mimar farkı okur, dört denetimi kendi kopyasında koşar, sözleşmeye uyumu ve 404 davranışını testlerden doğrular. `risk:dusuk`: denetçi ACCEPT'i aranmaz. Birleştirme Y-019. Kurucunun telefonda görmesi kabul şartı değildir; görünüm itirazı ayrı küçük işle düzeltilir.
