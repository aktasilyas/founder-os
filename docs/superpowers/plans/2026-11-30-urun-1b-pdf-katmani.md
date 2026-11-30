# ÜRÜN-1b: kalem kiti, ikinci dilim (PDF katmanı)

Sınıf: `risk:orta`. Yetki: `YETKILER.md` Y-017. Karar: K-043 (#111). Uygulayan: Claude Code (Opus 5.5), tek oturum, `ink-kit` deposunun kendi worktree'si. Kaynak: `aktasilyas/pdf-drawing-tool` (Elyanotes), sabit uç `cf23e8389efb088375a8c70727f9ec323823437c` (ÜRÜN-1a ile aynı). Rapor: `ink-kit` `docs/reports/urun-1b-rapor.md`; issue'ya her görev sonunda tek satır. **Ön koşul:** ÜRÜN-1a (#114) `ink-kit` `main`'e birleşmiş olmalı; bu dilim onun `ink_core` ve `ink_canvas` paketlerinin üstüne kurulur.

## Beş satır

- **Sonuç:** Üçüncü paket `ink_pdf`. PDF'i içe aktarır, sayfaları `InkCanvas`'ın arka planı olarak gösterir, sayfa üstüne çizilenleri PDF olarak dışa verir (vektör çizgi, gerekirse raster yedek).
- **Neden:** Kitin satış cümlesi "kalem ve PDF işaretleme"dir. Rakip kurumsal SDK'ların ana özelliği budur (#111 aday kartı).
- **En küçük kanıt:** Test PDF'i içe aktar, ilk sayfaya bir çizgi çiz, dışa ver. Çıkan PDF'te sayfa sayısı ve çizgi katmanı testte doğrulanıyor. Örnek uygulamada "PDF aç, çiz, kaydet" akışı derleniyor.
- **Maliyet:** tek oturum, tahmin 2–3 saat. Harcama yok. Kurucu yükü: oturumu başlatmak ve birleştirmek.
- **Dur:** Bir PDF servisi Riverpod ya da uygulama servisi olmadan çalışmıyorsa ve ayırmak kaynak davranışını değiştirecekse dur ve rapora yaz.

## Hazır seçenekler (K-028)

Kaynakta zaten kullanılan iki paket: `pdfx` (görüntüleme; Android ve iOS'ta yerel PDF görüntüleyici, web'de pdf.js) ve `pdf` (PDF yazma). İkisi de açık kaynak; lisansları `THIRD_PARTY_NOTICES.md`'ye girer. Yeni PDF motoru yazılmaz, ücretli SDK alınmaz.

## Kapsam

Değişir: `packages/ink_pdf/**`, `example/**` (PDF ekranı), `README.md` (PDF bölümü), `THIRD_PARTY_NOTICES.md`, `docs/reports/**`. Kaynaktan taşınacak dosyalar (yaklaşık 3.900 satır, `drawing_ui/lib/src/`): `services/pdf_loader`, `pdf_page_renderer`, `pdf_to_page_converter`, `pdf_import_service`, `pdf_render_queue`, `pdf_exporter`, `pdf_export_service`, `pdf_export_models`, `pdf_content_painter`, `vector_pdf_renderer`, `pdf_vector_shapes`, `raster_pdf_renderer`, `pdf_raster_layer_renderer`, `models/pdf_info`. Testleri de: `test/services/pdf_*`, `raster_pdf_renderer_test`, `test/integration/pdf_workflow_test` ve `multi_page_workflow_test`.

Dokunulmaz: `ink_core` ve `ink_canvas`'ın genel API'si (gerekirse yalnız ekleme; kırıcı değişiklik dur nedenidir), Elyanotes deposu, `founder-os` deposu, yayın, fiyat, ödeme.

## Görevler

- [ ] **Görev 1, içe aktarma ve görüntüleme:** `pdf_loader`, `pdf_page_renderer`, `pdf_to_page_converter`, `pdf_render_queue`, `pdf_info` taşınır. `pdf_render_provider` (Riverpod) yerine düz bir sınıf ya da `ChangeNotifier` gelir. `pdf_import_service`'te `path_provider` kullanımı bir parametreye (çıkış klasörü) dönüşür. Testler taşınır, yeşil.
- [ ] **Görev 2, dışa verme:** dışa verme dosyaları taşınır. `pdf_exporter`'ın `drawing_ui` içe aktarmaları `ink_canvas`'a yönlenir. Testler yeşil.
- [ ] **Görev 3, tuval bağı:** PDF sayfası `InkCanvas`'a arka plan olarak verilir (`ink_canvas`'a yalnız eklemeyle). Bütünleşme testi: içe aktar, çiz, dışa ver, sayfa sayısını ve çizgi katmanını doğrula.
- [ ] **Görev 4, örnek ve belge:** örnekte "PDF aç, çiz, kaydet" ekranı (dosya seçimi örnekte kalır, kitin bağımlılığı olmaz). README'ye PDF bölümü, `THIRD_PARTY_NOTICES.md`'ye `pdfx` ve `pdf` lisansları.
- [ ] **Görev 5, teslim:** her pakette `dart format --set-exit-if-changed .`, `flutter analyze` (sıfır bulgu), `flutter test`; örnekte `flutter build apk --debug`. Test sayıları önce ve sonra. Taslak PR, issue'ya tek satır, dur.

## Global Constraints

ÜRÜN-1a'nın Global Constraints bölümü ve #114'teki denetçi notları aynen geçerli: hak başlıkları korunur, bağımlılık sürümleri sabitlenir, hakkı şüpheli dosyada dur, sır yok, yayın izni yok. Yeni bağımlılık yalnız kaynakta zaten olan (`pdfx`, `pdf`, `vector_math`); `path_provider` ve `file_picker` kite girmez, yalnız örnekte kalır. En çok bir düzeltme turu.

## Başlatma ve kabul

Oturumu kurucu kendi eliyle başlatır (Y-017 şart 4; #114'teki denetçi düzeltmesi). İstem issue gövdesinde yazılıdır. Mimar farkı okur, denetimleri kendi kopyasında koşar, taşınan dosyaları kaynak uçla karşılaştırır. `risk:orta`: aynı SHA için denetçi ACCEPT'i şart. Birleştirme Y-019 (uygulayıcının PR'ı, sınıf içi).
