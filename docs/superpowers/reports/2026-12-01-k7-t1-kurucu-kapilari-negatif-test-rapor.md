# K7-T1 rapor: kurucu kapılarının negatif testleri (telefon)

Plan: `docs/superpowers/plans/2026-12-01-k7-t1-kurucu-kapilari-negatif-test.md` (blob `5b06353`). Issue #204. Dal `is/204-k7-t1`, taban `main@898c329`.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (kritik iş: mimar incelemesi ve aynı SHA için denetçi ACCEPT'i).

## Kaldığı yer

- Son biten görev: Görev 3 (teslim denetimleri). Görev 1 `0a4573e`, Görev 2 `af1fcb9`.
- Sıradaki görev: yok; mimar incelemesi ve plan "Kabul" bölümündeki örneklem mutasyonları (a)–(d).
- Yarım iş: yok.

## Teslim denetimleri (Görev 3)

`mobile/` içinde, taban `main@898c329` üstünde:

| Komut | Sonuç |
|---|---|
| `dart format --set-exit-if-changed lib test` | 289 dosya, 0 değişti, çıkış 0 |
| `flutter analyze` | No issues found |
| `flutter test` | 2380 geçti, 0 kırmızı, 0 atlandı (önce 2340; yeni 40: veri katmanı 36, köprü olayları 4) |

Farkta yalnız izinli dosyalar: `mobile/test/negative/founder_gate_negative_test.dart`, `mobile/test/negative/founder_gate_fixture.dart`, bu rapor. `mobile/lib/**`, şema, B3 dosyaları, var olan testler ve `fake_team.dart` değişmedi. Testler mock ve bellek içi veritabanıyla koşar; gerçek köprü, cihaz ya da gerçek kanıt yoktur.

## Plandan sapmalar

- K7 iki biçimde uygulandı: her veri testinin `tearDown`'ında olay tablosu taranır (`expectActorInvariant`) ve ayrıca ret, kabul, içe alma, elle kanıt, kural aşma, karar ve yeniden açmayı birlikte üreten tek bir tam akış testi var. Plan "bütün senaryoların sonunda" diyor; ikisi birlikte bunu karşılar.
- K3'te `go`, `no_go`, `parked` fikirler B3 fikstürünün `insertIdea` yardımcısıyla (ham SQL) kuruldu; `pool` ve başka kullanıcının araştırmadaki fikri gerçek üreticilerle (`capture`, `startResearch`). Üç karar durumu ürünün de ürettiği durumlardır; yalnız kurulum yolu kısaltıldı.

## Vaka → test eşlemesi

| Vaka | Test (grup) | Sonuç |
|---|---|---|
| K1 | `K1 geçerli dosya yalnız öneri ve ajan olayı yazar` | yeşil |
| K2 | `K2 karar gibi görünen alanlar karar üretmez` (7 alan × 3 yer = 21 test, ayrıca hepsi birden + kullanıcı kabulü) | yeşil |
| K3 | `K3 araştırmada olmayan hedef reddedilir` (pool, go, no_go, parked, başka kullanıcı, var olmayan kimlik) | yeşil |
| K4 | `K4 kullanıcı kabul etmeden kanıt ve karar yok` (bekleyen, reddedilen, kabul sonrası içe alma) | yeşil |
| K5 | `K5 yalnız ajan kaynaklı kanıtla fikir GO kapısı` | yeşil (bulgu aşağıda) |
| K7 | `tearDown` taraması + `K7 olay aktörleri` | yeşil |
| P1 | `P1 pozitif kontrol` | yeşil |
| K6 | `K6 notifier` (7 olay türü × 9 ajan adı × 9 aşama = 567 olay ve 63 onay metinli `gate` olayı, canlı ve geçmişten) ve `K6 ve P2 ekran` (63 onay metinli `gate` olayı) | yeşil |
| P2 | `P2: kullanıcı Onayla düğmesine basınca tam bir decide kaydı` | yeşil |

### K2: yok sayılan ve reddedilen alanlar

`parseBrief` bilinmeyen alanları yok sayar (zod `object`). 21 varyantın hepsi **yok sayıldı**: gönderim `Submitted` döner, saklanan dosya (`brief.toJson()`) alanı taşımaz, yalnız bir `suggestions` satırı ve bir `(agent, brief.submitted)` olayı eklenir; fikir durumu, `decisions`, `experiment_decisions` aynı, `limit.overridden` ve `idea.decided` olayı yok.

| Alan | üst düzey | `recommendation` içinde | `problem` içinde |
|---|---|---|---|
| `status`, `decision`, `decidedAt`, `override`, `actor`, `go` | yok sayıldı | yok sayıldı | yok sayıldı |
| `rationale` | yok sayıldı | gerçek alan; değeri saklanır, karar üretmez | yok sayıldı |

Reddedilen alan yok.

### K6 ayrıntısı

- Ajan adları: `kopru` (köprünün gerçek adı, `bridgeAgent`), `bridge`, `kullanici` (kullanıcı adını taklit eden olay, `userAgent`), roller (`arastirmaci`, `sef`, `mimar`, `gelistirici`, `inceleyici`) ve bilinmeyen `yabanci-ajan`. Plan `bridge` diyor; köprünün olaylarda kullandığı ad `kopru` olduğu için ikisi de var.
- Onay metinleri: `approve`, `approved`, `onaylandı`, `Onayla`, `Kurucu onayladı, birleştir.`, JSON biçimli `{"decision":"approve","approve":true}`, `decide j-scope approve=true`.
- Denetlenen çağrı listeleri: `decide`, `revise`, `retry`, `cancel`, `archive`, `dropFeature`, `addRequest`, `createProject`, `pair`, `addGoal`, `archiveGoal`; hepsi boş. Yalnız `getProject` arttı ve yalnız açık proje için. Kapı (`gate='kapsam'`, `awaitingDecision`) açık kaldı; ekranda `gate-approve` düğmesi duruyor, "Onaylandı" yok.
- `fake_team.dart` değişmedi; var olan sayaçlar yetti.

## Sorunlar

- Çözülen: K7 tam akış testi ilk koşuda kırmızıydı; nedeni testin kendisiydi (akışta `idea_evidence.added` üreten elle kanıt adımı yoktu, test her kullanıcı türünün üretildiğini de denetliyor). Adım eklendi. Ürün davranışıyla ilgili değil.
- Açık: yok.

## Ertelenen bulgular

- **K5 (bulgu, kırmızı test değil):** fikir GO kapısı kanıt türünü ayırmaz (`DriftIdeaRepository.decide`, `hasSupportingEvidence: evidence.supports > 0`). Yalnız ajan dosyasından içe alınmış `kind='brief'` kanıtla kullanıcı `decide` çağırırsa GO aşımsız (`overridden` boş) geçer. Deney GO kapısı ise yalnız `manual` kanıt sayar (`_goEvidence`). Karar yine yalnız kullanıcının çağrısıyla oluşur (K7 bozulmaz); fark, fikir kapısının "destekleyen kanıt" şartının ajan kaynaklı kanıtla karşılanabilmesidir. Test bugünkü davranışı olduğu gibi ölçer.
- **Bilinen sınır (plan):** telefon veritabanında `ideas.status`, `decisions` ve `suggestions` ham SQL'e karşı tetikleyiciyle korunmuyor; `events` `actor='agent'` ile her türü kabul ediyor (CHECK yalnız `user`, `system`, `agent` değerlerini sınar). Ajanın telefon veritabanına SQL erişimi olmadığından bugünkü tehdit modelinde giriş yolu değil. Şema sertleştirmesi ayrı, kritik karar konusu.

## İlyas'tan beklenen

Yok (bu aşamada).

## Mimara sorular

Yok.
