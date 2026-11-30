# ÜRÜN-1a: kalem kiti, ilk dilim (çekirdek ve ince tuval)

Sınıf: `risk:orta`. Yetki: `YETKILER.md` Y-017. Karar: K-043 (#111). Uygulayan: Claude Code (Opus 5.5), tek oturum, ürün deposunun kendi worktree'si. Ürün deposu: `aktasilyas/ink-kit` (özel; çalışma adı, satış adı sonra). Kaynak: `aktasilyas/pdf-drawing-tool` (Elyanotes), sabit uç `cf23e838`. Rapor: ürün deposunda `docs/reports/urun-1a-rapor.md`; issue'ya her görev sonunda tek satır.

## Beş satır

- **Sonuç:** Elyanotes'un motorundan bağımsız, Riverpod'suz iki paket ve çalışan bir örnek uygulama: `ink_core` (saf Dart) ve `ink_canvas` (Flutter `InkCanvas` bileşeni: kalem, fosforlu kalem, silgi, geri al ve yinele).
- **Neden:** K-043, ilk gerçek ürün aday 1. Kod kurucunun (#111). Kurumsal SDK'lar fiyatı satışla veriyor, ücretsiz paketler basit; ara boşluk fiyatı açık ve profesyonel bir kalem motoru.
- **En küçük kanıt:** `ink_core` testleri yeşil, `InkCanvas` widget ve golden testleri yeşil, örnek uygulama `flutter build apk --debug` ile derleniyor, paketlerde uygulamaya özgü bağımlılık yok.
- **Maliyet:** tek oturum, tahmin 2–3 saat. Harcama yok. Kurucu yükü: depoyu açma sözü ve birleştirme.
- **Dur:** kaynak kodda kurucuya ait olmayan kod izi (başka yazar, kopya başlığı, lisans metni) çıkarsa, ya da çekirdeği ayırmak Elyanotes'ta değişiklik gerektirirse dur ve rapora yaz.

## Hazır seçenekler (K-028)

Rakip ve hazır paket taraması #111 aday kartındadır (yorum 7270100777). Nutrient, PSPDFKit ve ComPDF fiyatı satış görüşmesiyle veriyor. Syncfusion ticari ama küçük ekiplere ücretsiz. scribble, pencil_field, stylet ve flutter_pdf_annotations MIT ve basit. Kendi motorumuz hazır ve test edilmiş (`drawing_core` 48, `drawing_ui` 111 test dosyası). Seçim: yeniden yazmak yok, var olanı paketlemek.

## Kapsam

Ürün deposunda değişir: `packages/ink_core/**`, `packages/ink_canvas/**`, `example/**`, `README.md`, `LICENSE`, `THIRD_PARTY_NOTICES.md`, `docs/reports/**`, CI dışı yardımcı betikler.

Dokunulmaz: Elyanotes deposu (yalnız okunur, sabit uçtan kopya alınır); `founder-os` deposu (rapor satırları issue yorumudur); pub.dev, mağaza, tanıtım sayfası, fiyat, ödeme (ilk satış kartı ayrı gelir, K-030 karar 3).

## Görevler

- [ ] **Görev 1, çekirdek:** `drawing_core` sabit uçtan `ink_core`'a kopyalanır, paket adı değişir. Uygulamaya özgü modeller çıkar (`audio_recording`, kapak ve şablon kayıtları). Kalan testler taşınır ve yeşil. Bağımlılık yalnız `meta` ve `equatable`.
- [ ] **Görev 2, çizim katmanı:** `drawing_ui/lib/src/rendering/**`, Riverpod'suz ressamlar (`stroke_painter`, `live_stroke_painter`, `active_stroke_layer`, `passive_layer_painter`, `eraser_cursor_painter`, `page_background_painter`) ve `drawing_controller` `ink_canvas`'a taşınır. Riverpod, `shared_preferences`, ses, `phosphor_icons` ve markalı tema bağımlılığı girmez. İlgili golden testler taşınır.
- [ ] **Görev 3, `InkCanvas`:** yeni ince bileşen; `DrawingController` ile çalışır, Riverpod yok. Kalem türü, renk ve kalınlık parametre olarak verilir; silgi; geri al ve yinele; belgeyi JSON olarak al ve ver. Araç çubuğu kitin parçası değildir; örnek uygulama `flutter_pen_toolbar`'ı (MIT, kurucunun) kullanır. Widget testleri: çizgi çizme, silme, geri alma, JSON gidiş dönüş.
- [ ] **Görev 4, örnek ve belge:** `example/` tek ekran (tuval ve araç çubuğu). `README.md`: kurulum, beş satırlık kullanım, pen türleri listesi. `LICENSE`: "All rights reserved", değerlendirme amaçlı taslak (satış lisansı ilk satış kartında). `THIRD_PARTY_NOTICES.md`: bağımlılıkların lisansları ve tedbir olarak perfect-freehand (MIT) atfı (`stroke_outline.dart` onu referans olarak okuduğunu söylüyor).
- [ ] **Görev 5, teslim:** her pakette `dart format --set-exit-if-changed`, `flutter analyze` (sıfır bulgu), `flutter test`; örnekte `flutter build apk --debug`. Test sayıları rapora. Taslak PR, issue'ya tek satır, dur.

## Global Constraints

Ürün deposunda yalnız worktree'de çalışılır; `main`'e doğrudan push yok; dal `is/<no>-urun-1a`. Yeni paket yalnız kaynakta zaten olan ya da Flutter SDK'sının parçası olan. Ağ: yalnız `flutter pub get`. Sır yok; `.env` ya da anahtar depoya girmez. Elyanotes deposuna yazılmaz. En çok bir düzeltme turu. Başlangıç ve bitiş saati rapora.

## Başlatma

Ürün deposunda `fos-is` becerisi yok, bu yüzden Y-011'in istem biçimi tutmaz. Oturumu mimar başlatır, ama yalnız kurucunun o turdaki açık sözüyle (Seçenek A eşdeğeri). Çalışma klasörü ürün deposu, worktree açık; istem bu planın yolu ve issue numarası. Kurucu gözetimindedir.

## Kabul

Mimar farkı okur, denetimleri kendi kopyasında koşar; kopyalanan dosyaları kaynak uçla karşılaştırır, paket bağımlılıklarını `pubspec.yaml`'dan doğrular. `risk:orta`: aynı SHA için denetçi ACCEPT'i gerekir. Birleştirme Y-019 (yeni depo olduğu için ilk PR'ı kurucu birleştirir; sonraki dilimler Y-019).
