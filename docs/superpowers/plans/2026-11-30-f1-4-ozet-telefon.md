# F1-4: günlük özet, telefon tarafı (Bugün ekranının başında "Son 24 saat" kartı)

Sınıf: `risk:dusuk`. Yetki: `YETKILER.md` Y-017. Uygulayan: Claude Code (Sonnet 5.5), tek oturum, kendi worktree'si. Dal: `is/<no>-f1-4-ozet-telefon`. Rapor: `docs/superpowers/reports/2026-11-30-f1-4-ozet-telefon-rapor.md`. F1-2 (köprü) ile aynı anda yürüyebilir; köprüye değil, F1-2 planındaki sözleşmeye göre yazılır.

## Beş satır

- **Sonuç:** Bugün ekranında ofis kartının altında, "Senden beklenen" bölümünün üstünde "Son 24 saat" kartı. Kartta köprünün özet satırları ve dört küçük sayı var: biten, bekleyen, düşen işler ve etkin projeler.
- **Neden:** F1 "günlük özet"; Bugün ekranı yönetim paneline döner (revizyon kararları §8).
- **En küçük kanıt:** ağ geçidi, notifier ve widget testleri yeşil. Köprü eskiyse (uç 404) kart görünmez, ekranın geri kalanı bozulmaz.
- **Maliyet:** tek oturum, tahmin 45–60 dk. Kurucu yükü: yok.
- **Dur:** sözleşmede eksik ya da çelişkili bir alan bulunursa tahmin etme; dur ve rapora yaz.

## Sözleşme

`docs/superpowers/plans/2026-11-30-f1-2-gunluk-ozet-kopru.md` "Sözleşme" bölümü, birebir. Satırlar (`lines`) köprüden geldiği gibi gösterilir, telefonda metin üretilmez. Hedef sayıları (`goals`) bu kartta gösterilmez; Hedefler bölümü onları zaten gösteriyor.

## Kapsam

Değişir: yeni `mobile/lib/domain/team/digest.dart` (model ve çözümleme; `team_decoding.dart` düzeni), `team_gateway.dart` (`getDigest`), `http_team_gateway.dart` (404 "desteklenmiyor": F1-3'teki `unsupportedOn404` yolu), `mobile/lib/presentation/today/` (notifier durumu, yeni `widgets/digest_card.dart`, `today_screen.dart` yerleşimi), `app_tr.arb` ve üretilen yerelleştirme dosyaları, `mobile/test/**` (sahte ağ geçitleri yeni yöntemi alır), rapor.

Dokunulmaz: `bridge/**`, `src/**`, `pubspec.yaml` ve kilit, telefon veritabanı şeması, öteki ekranlar, Hedefler bölümünün davranışı.

## Görevler

- [ ] **Görev 1, alan ve ağ geçidi:** model, çözümleme (eksik alan, negatif sayı ve 5'ten fazla satır hata sayılır), `GET /api/digest`, hata eşlemesi. Testler.
- [ ] **Görev 2, durum:** `TodayNotifier` özeti projeler ve hedeflerle birlikte okur. Özet okuması düşerse ötekiler yine görünür. Arka plan yenilemesinde geçici hata yüklü özeti korur. Testler.
- [ ] **Görev 3, arayüz:** mevcut kart ve başlık bileşenleriyle; renk, aralık ve yazı tipi `presentation/theme/` sabitlerinden. Dört sayı tek satırda, etiketleri `app_tr.arb`'de ("Biten", "Bekleyen", "Düşen", "Etkin proje"). Satırlar altında, en çok 5. Sıfır olan sayı soluk gösterilir. Kart dokunulabilir değildir. Testler: satırlar ve sayılar, hepsi sıfır, 404'te kartın görünmemesi, 390 px'te taşma yok.
- [ ] **Görev 4, teslim:** `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`, `flutter build apk --debug`. Test sayısı önce ve sonra (taban: `main`'deki sayı). Taslak PR; issue'ya tek satır; dur.

## Global Constraints

Kök `AGENTS.md` protokolü ve `docs/flutter/KURALLAR.md`. Cihaz ve köprü çalıştırılmaz. Yeni paket yok. En çok bir düzeltme turu. Başlangıç ve bitiş saati rapora.

## Kabul

Mimar farkı okur, denetimleri kendi kopyasında koşar, sözleşmeye uyumu ve 404 davranışını testlerden doğrular. `risk:dusuk`: denetçi ACCEPT'i aranmaz. Birleştirme Y-019.
