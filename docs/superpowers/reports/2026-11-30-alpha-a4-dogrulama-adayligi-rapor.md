# ALPHA-A4 rapor: doğrulama adaylığı kapısı (telefon)

- **Plan:** `docs/superpowers/plans/2026-11-30-alpha-a4-dogrulama-adayligi.md` (blob `7a60fdc`)
- **Issue:** #157 · **Dal:** `is/157-alpha-a4` · **Taban:** `03bd48d`
- **Uygulayan:** Claude Code, tek oturum (Y-011 ile CTO başlattı; yetki Y-017, Y-028). Alt ajan kullanılmadı.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (önce mimar incelemesi ve, `risk:orta` olduğundan, aynı SHA için denetçinin ACCEPT'i).

## Kaldığı yer

- Son biten: düzeltme turu R1 (taban `66afd4a`). Taslak PR #174.
- Sıradaki: yok; mimarın yeni uçta yeniden incelemesi.
- Yarım iş: yok.

## Görevler

### Görev 1: kural ve depo

- `canDecideGo(hasAcceptedBrief, {required hasSupportingEvidence, overrideReason})`: ihlaller K3, sonra `KANIT` sırasıyla döner; aşma bugünkü `_gate` ile aynı (kırpılmış gerekçe boş değilse geçer).
- `EvidenceViolation` (`rule == 'KANIT'`), `violation.dart` içinde.
- `DriftIdeaRepository.decide`: aynı işlem içinde, aynı sahiple `idea_evidence` okunur; özet domain'deki `summarize` ile hesaplanır. Go için `supports > 0` aranır. `idea.decided` yüküne `evidence: {supports, contradicts, score}` eklenir (her karar türünde); var olan alanlar aynı. Aşmada her ihlal için ayrı `limit.overridden` (`{rule, reason}`). Engellenen kararda durum, karar ve olay yazılmaz (`Blocked` işlem içinde yazımdan önce döner).
- Yeni testler (8):
  - `idea_rules_test.dart` (2): KANIT tek başına ve gerekçeyle; K3 ile KANIT birlikte ve sırası.
  - `idea_repository_test.dart` "KANIT (ALPHA-A4)" grubu (6): kanıtsız go engellenir ve hiçbir şey yazılmaz; yalnız çelişen kanıtla engellenir; destekleyen kanıtla geçer ve yükte özet; gerekçeyle aşma `limit.overridden {rule: KANIT}`; K3 ve KANIT birlikte döner ve aşılınca iki ayrı olay; no-go ve park kanıtsız serbest.

### Görev 2: ekran

- `widgets/decision_evidence_card.dart` (yeni): seçicinin üstünde kanıt kartı. Sayılar (`decisionEvidenceCounts`), kanıt yoksa "Henüz kanıt yok.", en çok üç çelişen iddia kayıt sırasıyla. Akış hata verirse tek satır uyarı.
- `decision_screen.dart`: seçicinin altında, araştırmadaki fikirde Go'nun anlamı (`decisionEvidenceGoMeaning`) yazar (öteki durumlarda bugünkü `goOnlyFromResearch`). Go seçiliyse ve çelişen kanıt varsa not (`decisionEvidenceContradictNote`); not denetim yapmaz.
- `rule_sheet.dart`: `KANIT` için simge (`LucideIcons.scale`). Başlık ve gövde `violation_text.dart` üzerinden (`ruleKanitTitle`, `ruleKanitBody`, ihlal metni `ruleKanitViolation`). Gerekçe alanı ve "İstisna olay kaydına yazılır." notu aynı.
- "Projeye dönüştür" eylemine ve fikir ayrıntısına dokunulmadı (sözleşme 6).
- Yeni testler (`test/presentation/ideas/decision_evidence_test.dart`, 8): özet kartı sayılar ve üç çelişen iddia sınırı, kart seçicinin üstünde; kanıtsız fikirde boş metin; çelişen kanıt notu yalnız Go'da ve kaydı engellemiyor; çelişen yoksa not yok; Go'nun anlamı; KANIT kural sayfası (gerekçe boşken pasif, gerekçeyle geçer, olay yazılır); K3 ve KANIT birlikte iki kart ve iki olay; 390 px ve metin ölçeği 2.0'da taşma yok.
- Golden: `A9.png` (kanıt kartı, Go'nun anlamı, not) ve `C2-K3.png` (arka plandaki kanıt kartı) güncellendi; başka golden değişmedi.

### Görev 3: sentetik uçtan uca test

`test/app/validation_candidacy_flow_test.dart` (2 test), `AppHarness` ile, uygulamanın tamamı 390 × 844'te:

1. Fikir yakalama sayfasından yakalanır; 24 saat sonra "Araştırmaya al"; ajanın dosyası depoya gönderilir (K7: yalnız öneri) ve ekrandan kabul edilir; "Dosyadan aktar" üç destekleyen kanıt getirir (puan 7); çelişen bir kanıt kanıt sayfasından elle girilir (puan 5). Karar ekranında özet, çelişen iddia, Go'nun anlamı ve not görünür; gerekçeli Go kural sayfası açılmadan kaydedilir. Fikir `go`; `idea.decided` yükü `{supports: 3, contradicts: 1, score: 5}`; `limit.overridden` yok. Fikir ayrıntısında "Projeye dönüştür" görünür, dokunulmaz; köprüye `createProject` çağrısı yok.
2. Dosyası kabul edilmiş ama kanıtsız fikirde Go: yalnız KANIT sayfası açılır, fikir araştırmada kalır; gerekçeyle geçilir, fikir `go`, `idea.decided` (özet sıfır) ve `limit.overridden {rule: KANIT, reason}` yazılır; proje açılmaz.

### Görev 4: teslim

Golden güncellemesi (`flutter test --update-goldens test/goldens`) Görev 3'ten sonra yeni değişiklik üretmedi. Denetimler aşağıda.

### Düzeltme turu R1 (#157 yorum 7291671960)

Yalnız test; `lib` değişmedi. Üç yeni test, `test/data/ideas/idea_repository_test.dart` "KANIT (ALPHA-A4)" grubunda:

- **R1-1** (2 test): geçici tetikleyici (`CREATE TEMP TRIGGER … WHEN NEW.type = 'limit.overridden' AND NEW.payload LIKE '%KANIT%'`, A2'deki yöntem) KANIT aşma olayını reddeder.
  - Kanıtsız fikirde gerekçeli Go hata verir; fikir `researching`, `decided_at` boş; `decisions` boş; `idea.decided` ve `limit.overridden` yok; olay sayısı aynı.
  - K3 ile KANIT birlikteyken (dosya yok, kanıt yok) önce yazılan K3 olayı da geri alınır; aynı denetimler.
- **R1-2** (1 test): kanıtsız fikirde gerekçeli Go, boş `rationale` ile `ValidationError(rationale)`, boş `rejectedAlternative` ile `ValidationError(rejectedAlternative)`; ikisinde de yazım yok.
- Testler ilk koşuda yeşil; kod değişikliği gerekmedi.
- Kapsam kaydı: `violation_text.dart` mimarın R1 yorumunda (madde 1) izinli kapsama alındı.

### Güncellenen var olan testler (sözleşme 4)

Kanıtsız go veren testlere destekleyen kanıt fikstürü (`test/support/evidence_fixture.dart`, `addEvidence`) eklendi; beklentiler korundu. Hiçbir test silinmedi ya da atlanmadı. Genel gerekçeyle aşma bu düzeltmede kullanılmadı.

1. `test/domain/ideas/idea_rules_test.dart` "canDecideGo: dosya yoksa K3, gerekçeyle aşılır": yeni zorunlu parametre `hasSupportingEvidence: true` verildi; beklentiler aynı.
2. `test/data/ideas/idea_repository_test.dart` "decide go: dosya yoksa K3; gerekçeyle geçer; karar ve olay yazılır": fikstür.
3. `test/data/ideas/idea_repository_test.dart` "kabul edilmiş dosya varken go istisnasız geçer": fikstür.
4. `test/data/ideas/idea_repository_test.dart` "olay payloadları web ile aynı": `idea.decided` beklentisine sözleşme 2'nin ek `evidence` alanı yazıldı; var olan alanlar aynı.
5. `test/data/brief/brief_repository_test.dart`: `setUp` içinde fikstür (dosyadaki altı K3 beklentisi ve bir istisnasız go aynı kaldı).
6. `test/presentation/ideas/decision_screen_test.dart` "go: araştırmadaki fikirde K3 sayfası açılır; …": fikstür.
7. `test/presentation/brief/brief_summary_card_test.dart` "kabul: dosya kabul edilir, …; Go kural sayfası açılmadan kaydedilir": fikstür.
8. `test/goldens/screens_golden_test.dart` "C2 · K3": fikstür (sayfada yalnız K3 kalır). "A9 · Karar ver": bir destekleyen ve bir çelişen kanıt.

## Denetimler

| Adım | Sonuç |
|---|---|
| `dart format --set-exit-if-changed lib test` | 0 değişiklik |
| `flutter analyze` | sıfır bulgu |
| `flutter test` | 1738/1738 yeşil (taban 1720, A3 raporundaki son sayı; +18 yeni: kural 2, depo 6, ekran 8, uçtan uca 2). R1 sonrası: 1741/1741 (önce 1738, +3) |
| `flutter build apk --debug` | başarılı (`app-debug.apk`); R1'de gerekmedi (`lib` değişmedi) |
| Katman ve metin denetimleri (`mobile/AGENTS.md` §3, §7, §9) | boş; `bridge/`, `src/`, `lib/data/db/`, `pubspec.yaml` farkı yok |


## Plandan sapmalar

- `lib/presentation/common/violation_text.dart` değişti. Planın Kapsam listesinde adı yok; ama `Violation` mühürlü sınıf olduğundan yeni ihlal türü buradaki üç `switch`'e eklenmeden derlenmez ve kural sayfasının başlık ile gövdesi buradan gelir (sözleşme 3).
- Kural sayfasındaki ihlal metni için anahtar `ruleKanitViolation` (sözleşme 7'deki `ruleKanit*` önekine uymak için; öteki kurallarda `violationK*`).
- Görev 1 ve 2 ayrı commit'tir, ama denetimler (biçim, analiz, tam test, golden) ikisinin birleşik ağacında koşuldu: mühürlü sınıf yüzünden Görev 1'in sunum değişikliği olmadan derlenmez ve Görev 1 ile 2 aynı test dosyalarına dokunur.
- Taban test sayısı bu oturumda ölçülemedi: taban koşusu düzenleme sürerken arka planda başladığından geçersiz oldu. 1720, A3 raporundaki `03bd48d` öncesi son sayıdır.

## Sorunlar

- Çözüldü: 390 px ve metin ölçeği 2.0 testinde Go seçici ekran dışında kaldı (`verdict-go` bulunamadı); test seçiciye kaydırarak dokunuyor.

## Ertelenen bulgular

- Yok.

## İlyas'tan beklenen

- Yok (cihaz ve köprü çalıştırılmadı).

## Mimara sorular

- Yok.
