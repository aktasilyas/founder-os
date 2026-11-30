# ALPHA-A3: kanıt ekranı ve kısa liste (telefon)

- **Sınıf:** `risk:orta`. Kanıt yazan ekranlar eklenir. Şema, köprü ve paketler değişmez.
- **Yetki:** `YETKILER.md` Y-017 ve Y-028.
- **Uygulayan:** Claude Code. Tek oturum, kendi worktree'sinde. Dal: `is/<no>-alpha-a3`.
- **Rapor:** `docs/superpowers/reports/2026-11-30-alpha-a3-kanit-ekrani-rapor.md`.
- **Bağımlılık:** ALPHA-A2 birleşmiş olmalı. Bu iş A2'nin depo arayüzünü ve sağlayıcısını kullanır.

## Beş satır

- **Sonuç:**
  - Fikir ayrıntısında, her durumda bir "Kanıt" bölümü görünür. Bölüm destekleyen ve çelişen kanıt sayısını, puanı ve kanıt listesini gösterir.
  - Kurucu elle kanıt girer; çelişen kanıt da girilebilir.
  - Kabul edilmiş araştırma dosyası varsa, dosyadaki kanıtlar tek dokunuşla aktarılır; tekrarlar atlanır.
  - Havuz kanıt puanına göre sıralanır. İlk üç fikir "Kısa liste" etiketi taşır.
- **Neden:** K-047 Alpha'nın kullanıcıya görünen yüzü. Program §3'te A3.
- **En küçük kanıt:** widget testleri yeşil; 390 px'te taşma yok; golden görüntüler güncel.
- **Maliyet:** tek oturum, tahmin 60–90 dk. Kurucu yükü yok.
- **Sonraki:** A4 bu bölümü karar ekranında özet olarak kullanır.

## Sözleşme

1. **Bölüm.**
   - Yeni dosya: `presentation/evidence/evidence_section.dart`.
   - `idea_detail_screen.dart` içinde, `_statusBlock`'tan sonra ve `_ImportanceCard`'dan önce yer alır. Her durumda görünür.
   - **Özet satırı:** destekleyen ve çelişen kanıt sayısı, puan.
   - **Liste:** en yeni kanıt üstte. Her satırda yön etiketi (`StatusTag`), güç, iddia, kaynak ve tarih bulunur. Kaynak bir adresse yalnız alan adı gösterilir.
   - **Boş durum:** tek satır metin.
2. **Elle giriş.**
   - Yeni dosya: `presentation/evidence/evidence_sheet.dart`. Biçim `capture_sheet.dart` ile aynıdır (`showModalBottomSheet`, `useRootNavigator`, `isScrollControlled`).
   - **Alanlar:** yön (destekler / çelişir), güç (zayıf / orta / güçlü), iddia (en çok 280 karakter), kaynak (en çok 500 karakter), tarih.
   - Tarihin varsayılan değeri `clockProvider` ile alınan bugündür.
   - `addManual` çağrılır.
   - `DuplicateEvidenceError` ve `ValidationError` sayfada iletiyle gösterilir; sayfa kapanmaz.
3. **Aktarım.**
   - "Dosyadan aktar" düğmesi yalnız fikrin kabul edilmiş araştırma dosyası varsa görünür. Bilgi `currentBriefProvider` ile ve dosyanın durumuna bakılarak alınır.
   - `importFromBrief` çağrılır. Sonuç bildirimle gösterilir: "n kanıt eklendi, m tekrar atlandı".
4. **Kısa liste.**
   - `ideas_screen.dart` havuz bölümü, sıralamayı `rankIdeas(pool, summaries)` ile yapar.
   - Kanıtı olan ilk üç fikrin `IdeaCard`'ında "Kısa liste" etiketi ve puan görünür.
   - Kanıtı olmayan fikirlerde etiket yoktur ve sıralama bugünkü gibidir. Depo sıralaması (`_partition`) değişmez.
5. **Sağlayıcılar.** `evidence_providers.dart` içine `ideaEvidenceProvider(id)` ve `evidenceSummariesProvider` eklenir. `_refresh` bunları da geçersiz kılar.
6. **Metin ve görünüm.**
   - Bütün metinler `app_tr.arb`'ye `evidence*` önekiyle yazılır.
   - Renk, aralık ve yazı tipi `presentation/theme/` sabitlerinden alınır.
   - Yön etiketlerinin metni "Destekler" ve "Çelişir"dir; ayrım yalnız renkle yapılmaz.

## Kapsam

**Değişir:**
- `mobile/lib/presentation/ideas/idea_detail_screen.dart`, `ideas_screen.dart`, `widgets/idea_card.dart`
- yeni `mobile/lib/presentation/evidence/**`
- `mobile/lib/l10n/app_tr.arb` ve üretilen yerelleştirme dosyaları
- `mobile/test/**`, `mobile/test/goldens/*.png` (yalnız bu ekranların görüntüleri)
- rapor

**Dokunulmaz:**
- `bridge/**`, `src/**`
- `mobile/lib/data/**`, `mobile/lib/domain/**`. A2'de eksik bir şey çıkarsa "takıldı" yazılır.
- karar ekranı, `pubspec.yaml` ve kilit dosyası

## Görevler

- [ ] **Görev 1, bölüm ve giriş (sözleşme 1, 2, 5, 6).** Önce testler:
  - boş durum, liste ve özet;
  - elle ekleme: destekleyen, çelişen, tekrar hatası, geçersiz alan;
  - 390 px'te taşma yok.
- [ ] **Görev 2, aktarım ve kısa liste (sözleşme 3, 4).** Testler:
  - kabul edilmiş dosyada düğme var; bekleyen dosyada ve dosya yokken yok;
  - aktarım iki kez yapılınca ikincisinde "0 eklendi";
  - havuz sırası puana göre; eşitlikte bugünkü sıra;
  - etiket yalnız kanıtlı ilk üç fikirde.
- [ ] **Görev 3, teslim.**
  - `flutter test --update-goldens test/goldens`. Değişen görüntüler raporda tek tek sayılır.
  - `mobile` klasöründe: `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`, `flutter build apk --debug`.
  - Test sayısı önce ve sonra yazılır.
  - Taslak PR açılır, issue'ya tek satır yazılır, durulur.

## Global Constraints

- Kök `AGENTS.md`, `mobile/AGENTS.md` ve `docs/flutter/KURALLAR.md`.
- Cihaz ve köprü çalıştırılmaz. Yeni paket yok.
- Alt ajan kullanımı Y-028 (c) ile sınırlıdır.
- En çok bir düzeltme turu.
- Sözleşme ile kod çelişirse rapora "takıldı" yazılır ve durulur.

## Kabul

- Mimar farkı okur ve denetimleri kendi kopyasında koşar.
- `risk:orta` olduğu için aynı SHA için denetçinin ACCEPT'i de gerekir.
- Birleştirme Y-019 ile yapılır.
