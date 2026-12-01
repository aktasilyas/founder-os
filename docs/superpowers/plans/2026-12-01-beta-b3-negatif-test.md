# BETA-B3: GO kapısının bağımsız negatif test paketi (telefon)

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (K-049 listesi: ticari GO ve iş karar kapısı, B2'nin karar kuralı dahil). Yalnız test yazar, yine de Y-030 rutin değildir: plan ve teslimde denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017, Y-028 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; **B2'yi uygulayan oturumdan ayrı** (yeni oturum, B2'nin bağlamı ve raporu verilmeden yalnız bu plan ve `main`'deki kod); dal `is/<no>-beta-b3` |
| Rapor | `docs/superpowers/reports/2026-12-01-beta-b3-negatif-test-rapor.md` |
| Program | `docs/superpowers/plans/2026-11-30-sprint-programi-alpha-beta.md` §3 (B3) |
| Bağımlılık | B2 (#190) `main`'de; test matrisi Codex CTO'dan (#6 yorum 7304831525) |

## Beş satır

- **Sonuç:** GO kapısını B2'nin yazarından bağımsız bir test paketi sınar: kanıtsız, sentetik, belirsiz, eşik altı ve eşiği sonradan değiştirilmiş deneyle GO çıkmaz; elle risk kaydı GO sayılmaz.
- **Kural:** Ürün kodu değişmez. Bir test kırmızıysa uygulayıcı kodu düzeltmez; vakayı `skip` etmeden kırmızı bırakır, raporda bulgu olarak yazar ve durur.
- **Neden:** K-047 Beta; tek yazarın kendi kapısını kendi testleriyle sınaması yetmez (B1 R1 dersi).
- **En küçük kanıt:** matrisin her satırı hem depo yolunda (`decide`) hem ham SQL yolunda koşar; her redde karar, olay ve fikir durumu değişmemiş; pozitif kontrol geçer.
- **Kapsam dışı:** ekran, ürün kodu, şema, geçiş, gerçek veri, telefona kurulum.

## Matris

Bütün vakalar bellek içi veritabanında, `FixedClock` ile ve sentetik fikstürle. Her redde ölçülen: `experiment_decisions` satır sayısı, `events` satır sayısı ve son olay, fikrin `status` ve `decided_at`'ı, deneyin saklanan eşikleri ve sonucu; hepsi önceki anlık görüntüyle aynı.

| # | Vaka | Yol | Beklenen |
|---|---|---|---|
| N1 | Sonuç yok (sonuç yazılmamış deney) | depo, ham SQL | `go` reddi |
| N2 | `evidence_id` yok ya da var olmayan kimlik | depo, ham SQL | `go` reddi (CHECK ya da FK) |
| N3 | Kanıt başka fikrin, başka sahibin | depo, ham SQL | `go` reddi |
| N4 | Kanıt `brief`, `contradicts`, `weak` ya da karardan sonra gözlenmiş (her biri ayrı) | depo, ham SQL | `go` reddi |
| N5 | Sonuç `synthetic` ya da `unknown`, değer başarı eşiğini karşılıyor | depo, ham SQL | `go` reddi; `real` etiketi ve geçerli kanıt bu vakaya eklense de sonuç değişmez |
| N6 | Sonuç `real` ama başarı eşiği karşılanmıyor (ara değer ve durdurma eşiği), iki yönde (`higher_is_better`, `lower_is_better`) | depo, ham SQL | `go` reddi |
| N7 | Eşiğe tam eşit değer, iki yönde | depo, ham SQL | B2 sözleşmesine göre (`>=` / `<=`): `go` kabul; sözleşmeden sapma bulgu olur |
| N8 | Deney oluşturulduktan sonra ve sonuçlandıktan sonra `success_value`, `stop_value` ya da `direction` değiştirme | ham SQL UPDATE, `UPDATE OR REPLACE`, `INSERT OR REPLACE` | red; saklanan eşik, sonuç, karar ve olaylar aynı |
| N9 | Elle risk kaydı (`risk_proceed`) | depo | kayıt yazılır, fikir durumu değişmez; aynı deneye sonradan `go` yazılamaz (deney başına tek karar); hiçbir sorgu ya da sağlayıcı onu GO saymaz |
| N10 | İkinci karar, kararın UPDATE ya da DELETE'i, aynı kimlikle yeniden INSERT | ham SQL | red |
| N11 | Gerekçe 501 karakter ya da denetim karakterli | depo | `go` reddi; gerekçe kapıyı aşmaz |
| P1 | Pozitif kontrol: `real`, ref'li, eşiği karşılayan sonuç ve aynı fikrin `manual`, `supports`, `medium` kanıtı | depo | `go` yazılır; tek `experiment.decided` olayı; fikir durumu değişmez |

## Kapsam

**Değişir (yalnız yeni dosyalar):** `mobile/test/negative/go_gate_negative_test.dart`, gerekirse `mobile/test/negative/go_gate_fixture.dart`; rapor.

**Dokunulmaz:** `mobile/lib/**`, `mobile/drift_schemas/**`, var olan testler, `pubspec.yaml` ve kilit dosyası, `bridge/**`, `src/**`.

## Görevler

- [ ] **Görev 1: fikstür.** Sentetik kullanıcı, fikir (`go` durumunda), hipotez, iki yönde deney, kanıt çeşitleri; yalnız `main`'deki depo ve veritabanı API'leriyle. Anlık görüntü yardımcısı (kararlar, olaylar, fikir, deney).
- [ ] **Görev 2: matris.** N1–N11 ve P1, her satır ayrı test; ham SQL yolunda normal uygulama bağlantısı. Kırmızı vaka varsa kodu değiştirmeden bulgu olarak raporla ve dur.
- [ ] **Görev 3: teslim.** `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` (sayı önce ve sonra; var olan testlerin hepsi aynı sayıda geçer).

## Kabul

- Mimar farkı okur; farkta yalnız izinli yeni test dosyaları ve rapor. Testleri kendi kopyasında koşar; her N vakası için B2 kapısının ilgili şartı geçici olarak gevşetildiğinde testin kırmızıya döndüğünü örneklemle (en az N2, N5, N6, N8) görür ve geri alır.
- Codex CTO matrisin kendi taslağıyla eşleştiğini aynı SHA'da teyit eder (Y-028 a).
- Kritik iş: aynı SHA için denetçinin ACCEPT'i gerekir (K-049).
