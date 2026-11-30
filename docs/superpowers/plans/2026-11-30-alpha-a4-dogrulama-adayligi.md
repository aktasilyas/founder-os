# ALPHA-A4: doğrulama adaylığı kapısı (telefon)

- **Sınıf:** `risk:orta`. Karar kuralı sıkılaşır; şema, köprü ve paket değişmez.
- **Yetki:** `YETKILER.md` Y-017, Y-028.
- **Uygulayan:** Claude Code, tek oturum, kendi worktree'si.
- **Dal:** `is/<no>-alpha-a4`.
- **Rapor:** `docs/superpowers/reports/2026-11-30-alpha-a4-dogrulama-adayligi-rapor.md`.
- **Bağımlılık:** ALPHA-A3 birleşmiş.

## Beş satır

- **Sonuç:** Go kararı fikri "doğrulamaya aday" yapar ve bunu ekranda açıkça söyler.
  - Go için en az bir destekleyen kanıt gerekir.
  - Kanıt yoksa kural, yazılı gerekçeyle aşılır ve olay kaydına geçer.
  - Çelişen kanıt karar ekranında görünür.
  - Karar olayı, o anki kanıt özetini saklar.
- **Neden:** K-047 ve program §3 A4. Bugünkü `go` kararı yalnız araştırma dosyasına dayanıyor ve ticari onay gibi okunabiliyor.
- **En küçük kanıt:** kural, depo ve widget testleri ile sentetik uçtan uca test yeşil.
- **Maliyet:** tek oturum, tahmin 60 dk. Kurucu yükü yok.
- **Alpha çıkışı:** bu işin uçtan uca testi Alpha sprintinin kabul kanıtıdır.

## Sözleşme

1. **Kural.**
   - `idea_rules.dart` `canDecideGo` yeni bir parametre alır: `bool hasSupportingEvidence`.
   - Yeni kural kimliği `KANIT`. `violation.dart` içinde `EvidenceViolation`, `rule == 'KANIT'`.
   - Kuralın denetim sırası K3'ten sonradır; iki ihlal birlikte dönebilir.
   - Aşma bugünkü `_gate` ile aynıdır: kırpılmış gerekçe boş değilse `GatePassed`.
2. **Depo (`drift_idea_repository.dart` `decide`).**
   - Aynı işlem içinde fikrin `idea_evidence` tablosunda `supports` kaydı var mı diye bakılır.
   - Aşma olursa bugünkü `limit.overridden` olayı yazılır: `{rule: 'KANIT', reason}`.
   - `idea.decided` yükü ek alan alır: `evidence: {supports, contradicts, score}`. Var olan alanlar değişmez.
   - No-go ve park kararları serbesttir.
3. **Karar ekranı (`decision_screen.dart`).**
   - Seçicinin üstünde kanıt özeti kartı durur: sayılar ve en çok üç çelişen iddia.
   - Go seçilince ve çelişen kanıt varsa not çıkar: "n çelişen kanıt var; gerekçende bunlara değin." Bu not denetim yapmaz.
   - Go'nun anlamı yeni bir metinle yazılır: "Go, fikri doğrulamaya aday yapar. Ticari onay değildir; deney ve kanıt sonra gelir."
   - Kural sayfası (`common/rule_sheet.dart`) `KANIT` için başlık ve gövde metnini gösterir. Gerekçe alanı ve "İstisna olay kaydına yazılır." notu bugünkü gibidir.
4. **Var olan testler.**
   - Kanıtsız go kararı veren testler artık engellenir. Bu testler **destekleyen kanıt fikstürü** eklenerek normal akıştan geçirilir. Genel bir gerekçeyle aşmak bu düzeltmede kullanılmaz; aşma ayrı testlerde sınanır.
   - Var olan kural testlerinin beklentileri korunur. Hiçbir test silinmez ya da atlanmaz.
   - Güncellenen her test raporda sayılır.
5. **İşlem bütünlüğü (R2).**
   - Engellenen kararda fikrin durumu, karar ve olaylar yazılmaz.
   - Aşılan kararda şunlar aynı işlemde yazılır: durum, karar, `idea.decided` (kanıt özetiyle) ve her ihlal için ayrı `limit.overridden`.
   - K3 ve `KANIT` ayrı ayrı denetlenir ve ayrı olaylarda kaydedilir.
   - Destek sorgusu ve kanıt özeti aynı sahip ve aynı işlem içindedir.
6. **Adaylık ile proje ayrımı.**
   - Go'dan sonra fikir ayrıntısındaki "Projeye dönüştür" eylemi (RADAR-1) yerinde kalır. Proje açmak ayrı ve elle yapılan bir adımdır.
   - Go kararı kendiliğinden proje açmaz. Proje açmak da ticari GO değildir; Gamma'ya geçiş gerçek kanıt ve kurucu kararı ister (K-047).
7. **Metinler.** `app_tr.arb` içinde `ruleKanit*` ve `decisionEvidence*`.

## Kapsam

**Değişir:**
- `mobile/lib/domain/ideas/idea_rules.dart`, `violation.dart`
- `mobile/lib/data/ideas/drift_idea_repository.dart`
- `mobile/lib/presentation/ideas/decision_screen.dart`, `widgets/**` (yalnız karar ekranı parçaları)
- `mobile/lib/presentation/common/rule_sheet.dart`
- `app_tr.arb` ve üretilen yerelleştirme
- `mobile/test/**`, karar ekranının golden görüntüleri
- rapor

**Dokunulmaz:**
- `bridge/**`, `src/**`
- `schema.drift` ve öteki veri dosyaları
- kanıt ekranı (A3)
- `pubspec.yaml`

## Görevler

- [ ] **Görev 1, kural ve depo (sözleşme 1, 2, 4, 5).** Testler önce:
  - kanıtsız go engellenir; durum, karar ve olay yazılmaz;
  - yalnız çelişen kanıtla go engellenir;
  - K3 ve `KANIT` birlikte aşılınca iki ayrı `limit.overridden` olayı yazılır;
  - destekleyen kanıtla go geçer;
  - gerekçeyle aşma `limit.overridden` olayını yazar;
  - K3 ve `KANIT` birlikte döner;
  - `idea.decided` yükünde kanıt özeti bulunur;
  - no-go ve park serbesttir.
- [ ] **Görev 2, ekran (sözleşme 3, 6, 7).** Widget testleri:
  - özet kartı;
  - çelişen kanıt notu;
  - Go'nun anlamını anlatan metin;
  - `KANIT` kural sayfası ve gerekçeyle geçiş;
  - 390 px'te taşma yok.
- [ ] **Görev 3, sentetik uçtan uca test.** Uygulama koşum ortamı (`test/support/app_harness.dart`) ile tek test, şu sırayla:
  - fikir yakalanır, araştırmaya alınır, araştırma dosyası kabul edilir;
  - kanıtlar aktarılır;
  - çelişen bir kanıt elle girilir;
  - gerekçeli go verilir; fikir `go` durumuna geçer ve olay kaydında kanıt özeti bulunur;
  - kendiliğinden proje açılmaz; "Projeye dönüştür" eylemi görünür ama dokunulmaz.

  İkinci test: kanıtsız fikirde go engellenir, sonra gerekçeyle geçilir.
- [ ] **Görev 4, teslim.**
  - Golden görüntüleri güncelle: `flutter test --update-goldens test/goldens`.
  - `dart format --set-exit-if-changed lib test`.
  - `flutter analyze`, sıfır bulgu.
  - `flutter test`; test sayısı önce ve sonra.
  - `flutter build apk --debug`.
  - Taslak PR aç, issue'ya tek satır yaz, dur.

## Global Constraints

- Kök `AGENTS.md`, `mobile/AGENTS.md` ve `docs/flutter/KURALLAR.md` geçerlidir.
- Cihaz ve köprü çalıştırılmaz.
- Yeni paket eklenmez.
- Alt ajan kullanımı Y-028 (c) ile sınırlıdır.
- En çok bir düzeltme turu yapılır.
- Kod sözleşmeyle çelişirse tahminle ilerlenmez: rapora "takıldı" yazılır ve durulur.

## Kabul

- Mimar farkı okur ve denetimleri kendi kopyasında koşar.
- `risk:orta`: aynı SHA için denetçinin ACCEPT'i de gerekir.
- Birleştirme Y-019 ile yapılır.
