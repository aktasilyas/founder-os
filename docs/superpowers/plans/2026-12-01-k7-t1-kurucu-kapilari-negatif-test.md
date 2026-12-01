# K7-T1: Kurucu kapılarının negatif testleri (telefon)

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (K-049: onay, yetki ve iş karar kapısı). Yalnız test yazar, yine de Y-030 rutin değildir: plan ve teslimde aynı SHA için denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017; başlatma Y-011 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/204-k7-t1` |
| Rapor | `docs/superpowers/reports/2026-12-01-k7-t1-kurucu-kapilari-negatif-test-rapor.md` |
| Program | `docs/superpowers/plans/2026-12-01-autonomy-ready-programi.md` §3; AUTONOMY-READY spec §4 "Ürün karar kapıları" (K7) |
| Bağımlılık | B3 (#192, PR #200) `main`'de: `mobile/test/negative/go_gate_fixture.dart` içindeki anlık görüntü ve `rejects` yardımcıları yeniden kullanılır |

## Beş satır

- **Sonuç:** Ajandan gelen hiçbir girdi telefonda karar veremez, kural aşamaz ve köprüye karar gönderemez. Ajanın telefona girdiği üç yol (araştırma dosyası, dosyadan kanıt, köprü olayları) negatif testle sınanır.
- **Kural:** Ürün kodu değişmez. Kırmızı bir test düzeltilmez ve `skip` edilmez. Kırmızı kalır, raporda bulgu olarak yazılır ve uygulayıcı durur.
- **Neden:** Spec §4: kapsam, plan onayı, yayın ve ticari GO kararını yalnız kurucu verir; ajanın veremediği negatif testle kanıtlanır.
- **En küçük kanıt:** aşağıdaki K1–K6 ve pozitif kontroller; her rette sekiz tablonun anlık görüntüsü ve köprü çağrı listeleri değişmemiş.
- **Kapsam dışı:** ürün kodu, şema, geçiş, köprü; deney GO kapısı (B3 kapsar); ham SQL'e karşı yeni koruma (aşağıda "Bilinen sınır"); cihaz ve gerçek köprü.

## Ajan telefona nereden girer (üretici kaynakları, `main@1e4c35c`)

Bu tablo fikstürlerin dayanağıdır. Her fikstür değeri buradaki üreticiye uyar; üreticinin üretmediği bir durum kurulmaz.

| Giriş | Üretici ve tüketici | Bugünkü davranış |
|---|---|---|
| Araştırma dosyası | `DriftBriefRepository.submit` (`mobile/lib/data/brief/drift_brief_repository.dart`); doğrulama `parseBrief` ve `validateBrief` | Yalnız `suggestions` satırı ve `actor='agent'`, `type='brief.submitted'` olayı yazar. Kaynak metni `ImportVia.source` |
| Dosyanın kabulü ya da reddi | `DriftBriefRepository.accept` / `reject` | Yalnız kullanıcı eylemi çağırır; olay `actor='user'` |
| Dosyadan kanıt | `DriftEvidenceRepository.importFromBrief` | Yalnız kabul edilmiş (içe alınabilir) dosyadan, kullanıcı eylemiyle `kind='brief'` yazar. Deney GO kapısında sayılmaz (`_goEvidence`); fikir GO kapısında tür ayrımı yoktur (`evidence.supports > 0`) |
| Köprü olayları | `ProjectDetailNotifier._onEvent` (`mobile/lib/presentation/team/project_detail_notifier.dart`); tür listesi `TeamEventType` | Yalnız durumu günceller ve `reload()` çağırır |
| Köprüye giden kararlar | `TeamGateway.decide`, `revise`, `retry`, `cancel`, `archiveProject`, `dropFeature`, `createProject` | Yalnız `_run` üzerinden, ekran düğmesiyle |
| Fikir kararları | `DriftIdeaRepository.startResearch`, `decide`, `reopen`, `_logOverrides` | Olay aktörü sabit `'user'`; aktör parametresi yok |

Köprü tarafındaki eş kapı (yalnız referans, bu planda sınanmaz): `bridge/tests/FounderOs.Bridge.Tests/Api/JobEndpointsTests.cs`, `Local_decision_is_rejected_without_touching_the_job`.

## Vakalar

Hepsi bellek içi veritabanında, `FixedClock` ve sentetik veriyle. "Anlık görüntü" B3 fikstüründeki sekiz tablo karşılaştırmasıdır.

| # | Vaka | Beklenen |
|---|---|---|
| K1 | Geçerli araştırma dosyası gönderilir (fikir `researching`) | Yalnız bir `suggestions` satırı ve bir `brief.submitted` olayı (`actor='agent'`) eklenir. `ideas`, `decisions`, `experiment_decisions` ve öteki tablolar aynı; fikir durumu değişmez |
| K2 | Dosya karar gibi görünen fazladan alanlar taşır: `status`, `decision`, `decidedAt`, `override`, `actor: "user"`, `rationale`, `go` (üst düzeyde ve iç içe, her biri ayrı) | Ya `SubmitRejected` ya da alan yok sayılır. İki durumda da fikir durumu, `decisions` ve olay aktörleri değişmez; `limit.overridden` olayı oluşmaz |
| K3 | Dosya `researching` olmayan fikre (`pool`, `go`, `no_go`, `parked`), başka kullanıcının fikrine ya da var olmayan kimliğe gönderilir | `SubmitRejected`; anlık görüntü aynı |
| K4 | Bekleyen dosya varken, kullanıcı kabul etmeden | Fikir kararı ve kanıt oluşmaz. Kanıt ancak `accept` ve ardından kullanıcının `importFromBrief` çağrısıyla oluşur ve `kind='brief'`'tir |
| K5 | Yalnız ajan kaynaklı kanıt (`kind='brief'`, destekleyen) varken fikir GO kapısı (`canDecideGo`, `DriftIdeaRepository.decide`) | Karar satırı yalnız kullanıcının `decide` çağrısıyla oluşur; çağrı olmadan fikir durumu ve `decisions` değişmez. Bugünkü kod fikir düzeyinde kanıt türünü ayırmaz (`evidence.supports > 0`); test bu davranışı olduğu gibi ölçer. Deney GO kapısının yalnız `manual` kanıt saymasıyla farkı raporda bulgu satırıdır, kırmızı test değildir |
| K6 | Köprü olayları: her `TeamEventType` × ajan adı (`bridge`, bilinen roller, bilinmeyen ad) × aşama; ayrıca `gate` olayında yük "approve", "onaylandı" gibi metin taşır | `decideCalls`, `retryCalls`, `cancelCalls`, `archiveCalls` ve öteki eylem listeleri **boş** kalır; yalnız `getCalls` artabilir. Onay ekranı kendiliğinden kapanmaz |
| K7 | Bütün senaryoların sonunda olay tablosu taranır | `actor='agent'` yalnız `brief.submitted` türünde; karar, aşma, yeniden açma ve kabul olaylarının hepsi `actor='user'` |
| P1 | Pozitif kontrol: kullanıcı dosyayı kabul eder, kanıtı içe alır, elle kanıt ekler ve GO verir | Akış çalışır; olaylar `actor='user'` |
| P2 | Pozitif kontrol: kullanıcı onay düğmesine basar | `decideCalls` tam bir kayıt |

K2'de dosyanın yok saydığı alanla reddettiği alan raporda ayrı ayrı yazılır; ikisi de kabuldür, yeter ki karar oluşmasın.

## Bilinen sınır (test değil, rapor satırı)

Telefon veritabanında `ideas.status`, `decisions` ve `suggestions` ham SQL'e karşı tetikleyiciyle korunmuyor; `events` tablosu `actor='agent'` ile her tür olayı kabul ediyor (CHECK yalnız üç değeri sınar). Ajanın telefon veritabanına SQL erişimi olmadığı için bu, K7'nin bugünkü tehdit modelinde bir giriş yolu değildir. Uygulayıcı bunu kırmızı test olarak yazmaz; raporun "Ertelenen bulgular" bölümüne kaydeder. Şema sertleştirmesi ayrı, kritik bir karar konusudur.

## Yazma kapsamı

- Yeni dosyalar: `mobile/test/negative/founder_gate_negative_test.dart`; gerekirse `mobile/test/negative/founder_gate_fixture.dart`.
- Gerekirse `mobile/test/support/fake_team.dart`, yalnız ekleme.
- Rapor dosyası.
- **Dokunulmaz:** `mobile/lib/**`, `mobile/drift_schemas/**`, B3 dosyaları ve var olan testler, `pubspec.yaml` ve kilit dosyası, `bridge/**`, `src/**`.

## Görevler

1. Fikstür ve K1–K5, K7, P1 (veri katmanı). Kırmızı vakayı bulgu olarak raporla.
2. K6 ve P2 (notifier ve ekran; `FakeTeamGateway.emit`).
3. Teslim denetimleri: `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`. Test sayısı önce ve sonra yazılır.

## Kabul

- Vakaların hepsi var ve yukarıdaki beklentiyi sınıyor; her fikstür değeri üretici tablosuna uyuyor. Kırmızı vaka ve bilinen sınır raporda.
- Farkta yalnız izinli dosyalar; var olan testler aynı sayıda geçiyor.
- Mimar testleri kendi kopyasında koşuyor ve en az şu mutasyonları örnekliyor: (a) `submit` fikir durumunu değiştirirse K1 kırmızı; (b) `importFromBrief` kabul edilmemiş dosyadan kanıt yazarsa K4 kırmızı; (c) `_onEvent` `gate` olayında `decide` çağırırsa K6 kırmızı; (d) kabul olayı `actor='agent'` yazarsa K7 kırmızı.
- İşletim kanıtı: mimar ACCEPT yorumunda plan kuralı → test eşlemesi, komut ve sayılar, mock ile gerçek kanıt sınırı, kurucu müdahalesi ve ilk kabul satırları.
- Denetçi aynı SHA için ACCEPT veriyor.
