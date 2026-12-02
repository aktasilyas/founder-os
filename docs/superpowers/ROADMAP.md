# Founder OS — Stratejik ilerleme haritası

> Kurucu görünümü · Son güncelleme: 2 Aralık 2026, ~20:15 (UTC+3; yalnız "Sprint 2" ve "Kapılı Hat geçişi" satırları güncel, öteki satırlar 30 Kasım `647b645` dayanağında) · Dayanak main: `f2d695b` · Bakım: mimar (CTO)
>
> Hedef: güvenli, düşük maliyetli, sürdürülebilir gelir üreten yarı otonom AI Venture Studio. Kurucu operasyonu değil önemli kararları yönetir.

**Durum anahtarı:** ✅ Kabul edildi / tamamlandı · 🟡 Uygulamada · 🔵 Plan hazır / kabul bekliyor · ⚪ Henüz başlanmadı · ⛔ Güvenlik kapısı kapalı.

## Büyük resim

```mermaid
flowchart TD
  A["✅ Vizyon ve GitHub ekip protokolü"] --> B["🟡 F0 Güvenlik temeli (1/6)"]
  B --> C["⛔ Gözetimsiz çalışma kapısı"]
  B --> D["🟡 F1 Company Core / Mission Control (ilk dilim)"]
  C --> E["⚪ F2 Opportunity Radar"]
  D --> E
  E --> F["⚪ F3 Şirket hafızası ve şablonlar"]
  F --> G["⚪ F4 Validation Engine"]
  G --> H["⚪ F5 İlk doğrulanmış ürün ve yayın"]
  H --> I["🎯 İlk gelir ve katkı marjı kanıtı"]
  D --> J["⚪ F6 Growth / Media MVP"]
  H --> K["⚪ F7 Yarı otonom portföy operasyonu"]
  J --> K
  classDef done fill:#d7f0d7,stroke:#2e7d32,color:#111
  classDef active fill:#fff3c4,stroke:#b58900,color:#111
  classDef blocked fill:#fce0e0,stroke:#b42318,color:#111
  classDef pending fill:#eeeeee,stroke:#888,color:#111
  class A done
  class B,D active
  class C blocked
  class E,F,G,H,I,J,K pending
```

Faz sırası onaylı [revizyon kararları §7](specs/2026-11-26-revizyon-kararlari-design.md) ile uyumludur. F6 belge üretimi F1 sonrasında paralel olabilir. İlk gelir ticari kilometre taşıdır, yeni mühendislik fazı değildir.

## Şimdi neredeyiz?

| Kalem | Durum | Kanıt / kalan |
|---|---|---|
| Vizyon ve ekip koordinasyon protokolü | ✅ | [PR #1](https://github.com/aktasilyas/founder-os/pull/1), [PR #3](https://github.com/aktasilyas/founder-os/pull/3) birleştirildi; otomatik yerel iş devri henüz doğrulanmadı |
| K5 mevcut köprü | 🔵 | Görev 1–8 bitti ([rapor](reports/2026-11-26-k5-sirket-sureci-kopru-rapor.md), `4024ebe`); kurucunun telefon kabulü ve A44 kararı bekliyor |
| F0-1 r3 | ✅ | [PR #4](https://github.com/aktasilyas/founder-os/pull/4) `main`'e squash ile birleşti (`9c1ec11`, 26 Kasım 2026). Altı görev, gerçek koşu, düzeltme turu R1, telefondan ret regresyonu; 818/818 test. Mimar ACCEPT, [denetçi ACCEPT](https://github.com/aktasilyas/founder-os/pull/4#issuecomment-7190733060) (SHA `344dfba`). N1 bu dilimle kapanmadı |
| F0-2 deneme | ✅ | [PR #15](https://github.com/aktasilyas/founder-os/pull/15) `main`'e merge commit ile birleşti (`26f6f16`, 27 Kasım 2026). Görev 1–6: ayrı hesap, kurucu yollarına doğrudan erişim reddi (S8 altında), WSL dağıtımı, git sertleştirmesi (fsmonitor, maintenance, textconv), bütün nesnelerin geri alınması; 822/822. Mimar ACCEPT, [denetçi ACCEPT](https://github.com/aktasilyas/founder-os/pull/15#issuecomment-7222418657) (`209ec49`), kurucu kabulü. Bu bir deneme teslimidir, kalıcı izolasyon kabulü değildir: B4 ve B2 açık, yeniden başlatma ve tünel ölçülmedi |
| **Ürün sprinti SPRINT-1** | ✅ | Kurucu 28 Kasım 2026'da kabul etti (K-029; [issue #28](https://github.com/aktasilyas/founder-os/issues/28)); planlanan 7 günün ilk gününde bitti. K5 şirket süreci telefondan uçtan uca kullanılıyor: yapım ekranı, yol haritası, "Düzelt", "Düzeltme iste", "İstek ekle", harcama. Telefonda iki kabul koşusu ([rapor](reports/2026-11-28-sprint-1-s5-kabul-kosusu-rapor.md)); ikincisinde altı iş kendiliğinden birleşti. Koşularda çıkan beş kusur (K1–K5) düzeltildi. Mimarın koşusu: köprü 856/856, mobil 1160/1160. Açık not: kalite eşiği kapısı ve düşen geliştirmeden sonra yeniden deneme telefonda hiç oluşmadı (testle kapalı). Köprü hâlâ yalnız kurucu başındayken ve sentetik projelerle çalışır |
| F0-2b | 🟡 | **Ortam adayı yok; F0-2b BLOCKED.** Üç dar ölçüm de aday çıkarmadı; üçünde de kurulum geri alındı. (1) PoC-B, hazır sandbox: Aşama 1 ölçümden önce durdu, negatif ölçüm yok ([PR #57](https://github.com/aktasilyas/founder-os/pull/57), `31b93b3`; betikler [PR #68](https://github.com/aktasilyas/founder-os/pull/68) ile kaldırıldı). (2) PoC-A, ayrı WSL2 dağıtımı (K-037, K-038): dosya ve program sınırı ölçüldü, dağıtımlar arası ağ sınırı yok, ana makineye ağ erişimi ölçülemedi; aday değil ([PR #84](https://github.com/aktasilyas/founder-os/pull/84), `7a86102`; [kapanış kaydı](https://github.com/aktasilyas/founder-os/issues/16#issuecomment-7259939734)). (3) K-040 ile yön yerel tam sanal makineye döndü (K-023'ün yerini aldı). PoC-C, VirtualBox, ağ kartsız konuk: dosya sınırı ölçülemedi, ağ ölçülmedi, eklentisiz `vboxguest` kanalı gözlendi; aday değil ([rapor](reports/2026-11-29-f0-2b-poc-c-tam-sanal-makine-rapor.md); [PR #93](https://github.com/aktasilyas/founder-os/pull/93), `ee106b0`; [mimar ACCEPT](https://github.com/aktasilyas/founder-os/pull/93#issuecomment-7262151824) ve [denetçi ACCEPT](https://github.com/aktasilyas/founder-os/pull/93#issuecomment-7262248904), ikisi de `d971bdc` için ve yalnız başarısız deney kaydı olarak). **Sonraki yön kayıtlı bir karar değil:** denetçi aynı yorumda yerel ortam araştırmasının ertelenmesini ve mevcut yetkilerle ürün değeri üreten küçük işlere dönülmesini önerdi; bu öneridir, `KARARLAR.md`'de karşılığı yok. F1'in ilk dilim planları [PR #100](https://github.com/aktasilyas/founder-os/pull/100) ile `main`'e girdi (`b3f33a7`); bu birleşme yön kararı kaydı değildir. P0: B4, B2 ve N1 açık; köprü yalnız kurucu başındayken ve sentetik projelerle çalışır |
| Paralel paket P-A (köprü belge ayrıştırıcıları) | ✅ | K-031 pilotu. [PR #60](https://github.com/aktasilyas/founder-os/pull/60) kurucu tarafından birleştirildi (`551b9a9`, 28 Kasım 2026). [Mimar ACCEPT](https://github.com/aktasilyas/founder-os/issues/58#issuecomment-7245080921) (uç `41956b3`), köprü 881/881, düzeltme turu yok. [Issue #58](https://github.com/aktasilyas/founder-os/issues/58)'in kapatılması kurucuda |
| P-B (CI ve F0-3 hazır seçenekler) | 🔵 | Salt okunur araştırma belgesi `main`'de ([PR #63](https://github.com/aktasilyas/founder-os/pull/63), `bdaed94`; [belge](specs/2026-11-28-pb-ci-ve-f0-3-hazir-secenekler.md)). Karar ve yetki içermez; F0-3 planının girdisidir. CI kurulumu ve F0-3 planı ayrı karar bekliyor |
| İş grupları P-C…P-G (köprü; K-034, K-035) | ✅ | Beş paket 29 Kasım'da birleşti: P-C F0-5 negatif testleri ([#69](https://github.com/aktasilyas/founder-os/issues/69), [PR #70](https://github.com/aktasilyas/founder-os/pull/70), `78ef3a4`); P-D köprü `net10.0`, kilit dosyası, zafiyet denetimi ([#72](https://github.com/aktasilyas/founder-os/issues/72), [PR #73](https://github.com/aktasilyas/founder-os/pull/73), `2773e71`); P-E depo kapsamlı `nuget.config` ([#77](https://github.com/aktasilyas/founder-os/issues/77), [PR #80](https://github.com/aktasilyas/founder-os/pull/80), `31e7b16`); P-F test azalma kapısı (sınıf dışı, K-036; [#78](https://github.com/aktasilyas/founder-os/issues/78), [PR #83](https://github.com/aktasilyas/founder-os/pull/83), `537273e`); P-G B-1 bakımının kalanı ([#96](https://github.com/aktasilyas/founder-os/issues/96), [PR #98](https://github.com/aktasilyas/founder-os/pull/98), `f92eb7d`; [mimar ACCEPT](https://github.com/aktasilyas/founder-os/pull/98#issuecomment-7261317523), köprü 976/976). Beş issue `durum:bitti` ile kapalı. Bunlar dilimdir: F0-3 ve F0-5 kapanmadı |
| SIR-1 sır envanteri (K-039, A54) | 🔵 | Salt okunur ad ve kapsam envanteri `main`'de ([belge](reports/2026-11-29-sir-envanteri.md), [PR #91](https://github.com/aktasilyas/founder-os/pull/91), `1a52ff8`). Kalıcı kullanıcı ortamında desene uyan üç ad var (köprü belirteci ve iki üçüncü taraf anahtarı); değer okunmadı. Yalnız envanterdir, sırların kaldırıldığını ya da taşındığını göstermez: taşıma, silme, iptal ve sır deposu ayrı karar ister. Gerçek ajan koşusundan önce çözülmeli |
| Ticari koşullar özeti (K-030 karar 3) | 🔵 | Araştırma notu `main`'de ([belge](specs/2026-11-29-ticari-kosullar-ozeti.md), [PR #95](https://github.com/aktasilyas/founder-os/pull/95), `c228041`; [denetçi T2 ACCEPT](https://github.com/aktasilyas/founder-os/pull/95#issuecomment-7262250235)). Hukuki izin ya da karar değildir |
| F1 ilk dilim (hedefler ve günlük özet) | ✅ | Dört iş 29–30 Kasım gecesi birleşti; hepsi tek teslim, düzeltme turu yok. F1-1 hedef kaydı, köprü, şema v5 ([#102](https://github.com/aktasilyas/founder-os/issues/102), [PR #106](https://github.com/aktasilyas/founder-os/pull/106), `cc1630c`; [mimar ACCEPT](https://github.com/aktasilyas/founder-os/pull/106#issuecomment-7262678159), [denetçi `F1-1/TESLIM` T1 ACCEPT](https://github.com/aktasilyas/founder-os/pull/106#issuecomment-7262763911)); F1-2 günlük özet, köprü ([#104](https://github.com/aktasilyas/founder-os/issues/104), [PR #108](https://github.com/aktasilyas/founder-os/pull/108), `b8db199`; [mimar ACCEPT](https://github.com/aktasilyas/founder-os/pull/108#issuecomment-7263094159)); F1-3 hedefler, telefon ([#103](https://github.com/aktasilyas/founder-os/issues/103), [PR #105](https://github.com/aktasilyas/founder-os/pull/105), `8c4bace`; [mimar ACCEPT](https://github.com/aktasilyas/founder-os/pull/105#issuecomment-7262670979)); F1-4 özet kartı, telefon ([#109](https://github.com/aktasilyas/founder-os/issues/109), [PR #110](https://github.com/aktasilyas/founder-os/pull/110), `647b645`; [mimar ACCEPT](https://github.com/aktasilyas/founder-os/pull/110#issuecomment-7263195583)). Mimarın koşusu (mimar beyanı; bağımsız koşulmadı): köprü 1056/1056, telefon 1237/1237. Birleştirme Y-019 ile. Bu, fazın tamamlanması ya da kabulü değildir. **Kayıt bekleyen kurucu yönü:** devir notuna ([PR #92](https://github.com/aktasilyas/founder-os/pull/92), birleşmedi) göre kurucu telefon testinden sonra F1'in sonraki dilimlerini durdurdu; bu yön `KARARLAR.md`'de kayıtlı değil, kayıt girene dek yeni karar sayılmaz |
| Codex ikinci uygulayıcı (KOORD-2) | ⚪ | Pilot durduruldu (K-030, 28 Kasım). Neden: izolasyon olmadığı için Codex komut başına onay istiyor ve her duruşta yeniden başlatılması gerekiyor; kurucu yükü kazançtan büyük ([#18](https://github.com/aktasilyas/founder-os/issues/18)). İzole ortam (F0-2b) kurulunca yeniden değerlendirilir |
| Sprint 2 (1 Aralık; ölçüm ve negatif testler) | 🟡 | Yedi iş `durum:bitti` ile kapandı: F0-5a ([#208](https://github.com/aktasilyas/founder-os/issues/208), [PR #226](https://github.com/aktasilyas/founder-os/pull/226), `f5e714b`); BETA-B3 ([#192](https://github.com/aktasilyas/founder-os/issues/192), [PR #200](https://github.com/aktasilyas/founder-os/pull/200), `898c329`); DUR-T1a ([#203](https://github.com/aktasilyas/founder-os/issues/203), [PR #213](https://github.com/aktasilyas/founder-os/pull/213), `6b9f814`); DUR-T1b ([#215](https://github.com/aktasilyas/founder-os/issues/215), [PR #218](https://github.com/aktasilyas/founder-os/pull/218), `216fb5d`); K7-T1 ([#204](https://github.com/aktasilyas/founder-os/issues/204), [PR #217](https://github.com/aktasilyas/founder-os/pull/217), `7c76e78`); A58-1 ([#209](https://github.com/aktasilyas/founder-os/issues/209), [PR #214](https://github.com/aktasilyas/founder-os/pull/214), `2b89220`); MC-1a ([#202](https://github.com/aktasilyas/founder-os/issues/202), [PR #229](https://github.com/aktasilyas/founder-os/pull/229), `5cd423c`). Kabul bekleyen teslimler (taslak PR, kritik sınıf; denetçinin aynı uçta ACCEPT'i şart): YEDEK-T1 ([#201](https://github.com/aktasilyas/founder-os/issues/201), [PR #230](https://github.com/aktasilyas/founder-os/pull/230)) ve MC-1b ([#236](https://github.com/aktasilyas/founder-os/issues/236), [PR #240](https://github.com/aktasilyas/founder-os/pull/240)). Platform kuyruğunda taslak: F0-4a ([PR #228](https://github.com/aktasilyas/founder-os/pull/228)), C4 ([PR #231](https://github.com/aktasilyas/founder-os/pull/231)), F0-6a ([PR #234](https://github.com/aktasilyas/founder-os/pull/234)); bağımsız .NET koşusu açık. Bu işler test, ölçüm ve sentetik veridir: gerçek entegrasyon, P0 kabulü ya da ticari GO sayılmaz (MOCK-FIRST). Güncel kuyruk: [#6](https://github.com/aktasilyas/founder-os/issues/6) |
| Kapılı Hat geçişi (K-052, Y-033; GP paketleri) | 🟡 | Derleme ve test artık GitHub koşucusunda bağımsız koşuyor. Biten paketler (2 Aralık): GP-00 geçiş kaydı ([#243](https://github.com/aktasilyas/founder-os/issues/243), [PR #245](https://github.com/aktasilyas/founder-os/pull/245), `c741704`); GP-02 köprü .NET CI ([#244](https://github.com/aktasilyas/founder-os/issues/244), [PR #246](https://github.com/aktasilyas/founder-os/pull/246), `a23c414`); GP-03 mobil Flutter CI ([#252](https://github.com/aktasilyas/founder-os/issues/252), [PR #258](https://github.com/aktasilyas/founder-os/pull/258), `f2d695b`). Ara iş KT-1: kırılgan köprü testi düzeltildi ([#253](https://github.com/aktasilyas/founder-os/issues/253), [PR #255](https://github.com/aktasilyas/founder-os/pull/255), `2dba5fe`). `main@f2d695b` üzerinde [koşu](https://github.com/aktasilyas/founder-os/actions/runs/46913045938) yeşil: köprü Linux 1.245, köprü Windows 1.248, mobil 2.396 (47'si altın görsel, Windows'ta). **Sürüyor, GP-11 (bekleyen teslimler):** üç PR'ın koşusu yeşil, ama denetçi üçünde de kabul vermedi (2 Aralık). Üç dal da `main`'in gerisinde; birleştirmeden önce güncellenip yeniden koşmalı. C4 fikstürü ([PR #231](https://github.com/aktasilyas/founder-os/pull/231)) için açık olan yalnız bu. MC-1b ([PR #240](https://github.com/aktasilyas/founder-os/pull/240)) ve YEDEK-T1 ([PR #230](https://github.com/aktasilyas/founder-os/pull/230)) için ayrıca plandaki mutasyon testleri eksik; bunları kimin, nerede koşacağı kurucu kararı bekliyor. **Sıradaki paketler:** GP-01 (kurucu), GP-04, GP-05. Açık riskler: altın görsel işinde geçici saat dilimi sabitlemesi ([#263](https://github.com/aktasilyas/founder-os/issues/263)); bir köprü testinde ara sıra görülen yarış; CI kendi dosyalarını henüz korumuyor (GP-04, GP-05). Bu geçiş gözetimsiz çalışmayı açmaz |
| Gözetimsiz çalışma | ⛔ | F0-1…F0-6 bütün P0 testleri geçmeden açılmaz |

## F0 — Güvenlik alt haritası

```mermaid
flowchart TD
  A["✅ F0-1 Köprü sertleştirme"] --> B["🟡 F0-2 Düşük yetkili yürütme"]
  A --> C["🟡 F0-3 Runtime ve tedarik zinciri"]
  A --> D["⚪ F0-4 Kimlik ve risk bazlı onay"]
  C --> E["🟡 F0-5 Kalite kapıları"]
  B --> F["⚪ F0-6 Dayanıklılık ve bütçe"]
  B --> K["⚪ K6 Tasarım aracı denemesi ve ekip"]
  A --> G{{"⛔ Tüm P0 kabul testleri"}}
  B --> G
  C --> G
  D --> G
  E --> G
  F --> G
  D --> H["🟡 F1 Company Core"]
  K --> H
  classDef done fill:#d7f0d7,stroke:#2e7d32,color:#111
  classDef active fill:#fff3c4,stroke:#b58900,color:#111
  classDef blocked fill:#fce0e0,stroke:#b42318,color:#111
  class A done
  class B,C,E active
  class G blocked
```

| Dilim | Durum | Çıkış kanıtı (özet) |
|---|---|---|
| F0-1 | ✅ | Ortam izolasyonu, fail-closed süreç, otomatik silmenin kaldırılması, korumalı yol kontrolü, gerçek koşu ve telefon regresyonu |
| F0-2 | 🟡 | Ayrı düşük yetkili yürütme, kurucu varlıklarına erişim reddi, ağ sınırı, yeniden başlatma. Deneme bitti ve kabul edildi (PR #15, `26f6f16`); F0-2b (ortam seçimi ve uygulama, #16) açık ve BLOCKED: üç dar ölçüm aday çıkarmadı |
| F0-3 | 🟡 | Desteklenen runtime, kilitli bağımlılıklar, zafiyet ve sır denetimleri. İki dilim birleşti: köprü `net10.0`, kilit dosyası ve zafiyet denetimi (P-D, PR #73, `2773e71`); paket kaynağı yalnız nuget.org (P-E, PR #80, `31e7b16`). Dilim kapanmadı |
| F0-4 | ⚪ | Cihaz bazlı kimlik, iptal, işlem imzası, replay reddi, kurtarma |
| F0-5 | 🟡 | Atlanamaz kalite kapıları, sentetik ihlal testleri. İki dilim birleşti: test boşaltma davranışının kaydı (P-C, PR #70, `78ef3a4`); test azalma kapısı (P-F, PR #83, `537273e`). Dilim kapanmadı |
| F0-6 | ⚪ | Lease/fencing, durdurma, geri yükleme, redaksiyon ve bütçe sınırları |

F0-1 ayrıntısı: [r3 planı](plans/2026-11-26-f0-1-kopru-sertlestirme.md). N1 bu dilimle kapanmaz.

- [x] F0-1 planı r3 ve bağımsız mimari inceleme
- [x] Görev kaydı ve taslak uygulama PR'ı
- [x] Görev 1 — gözetimli fizibilite ve dur kuralı (`9e68193`; dur kuralı tetiklenmedi)
- [x] Görev 2 — ortam izin listesi (`4d58d83`, 740/740)
- [x] Görev 3 — fail-closed kapsama ve git sertleştirme (`85eeb81`, 749/749)
- [x] Görev 4 — otomatik temizliği kaldırma ve yol denetimi (`2329e9c`, 794/794; plandan bir sapma, issue #2'de kararı ve kurucu onayı)
- [x] Görev 5 — yerel karar savunması (`bc54533`, 807/807; kalması ret regresyonuna bağlı)
- [x] Görev 6 — gerçek koşu (`f322664`; iki öldürme sonrası 0 süreç, sentetik sır 0 eşleşme, yerel karar 403)
- [x] Bağımsız teslimat incelemesi tur 1 ([denetçi](https://github.com/aktasilyas/founder-os/pull/4#issuecomment-7189555293): PARTIAL_ACCEPT, iki ek bulgu)
- [x] Düzeltme turu R1: otomatik klasör silme kalktı (`ff6b7d1`), kapsama hatası iletisi (`9bb6a23`); 818/818
- [x] Telefondan ret regresyonu (`344dfba`; kurucu kapsam kapısını telefondan reddetti, iş `rejected`, proje `stopped`; bilgisayardan ret iki adresten 403)
- [x] Denetçi ikinci tur ACCEPT (SHA `344dfba`)
- [x] Kurucu merge (squash, `9c1ec11`; K6 ara commit'leri `main` geçmişine girmedi)

F0-1'in kapatmadıkları: N1 açık; depo kaynaklı çalıştırma yolları (`core.fsmonitor` vb.) ve koşu başına süreç grubu F0-2'nin ilk işleri.

## Ürün ve gelir yolculuğu

| Faz | Durum | Hedef / önerilen ölçülebilir çıkış |
|---|---|---|
| F1 Company Core | 🟡 | Hedefler, karar kuyruğu, günlük plan ve özet; mobil/Bridge uyumu, K5b ve K6 kapsamı. İlk dilim birleşti (hedefler ve günlük özet; PR #105, #106, #108, #110). Karar kuyruğu ve günlük plan başlamadı; faz kapanmadı |
| F2 Opportunity Radar | ⚪ | İzinli 2–3 kaynaktan kanıtlı fırsat kartları; negatif kanıt, bütçe ve tekrar önleme |
| F3 Şirket hafızası | ⚪ | Sürümlü dersler, karar ve kanıtlar; asgari şablon manifesti |
| F4 Validation Engine | ⚪ | Küçük deney, ödeme isteği, edinim maliyeti ve devam/pivot/bırak kararı |
| F5 İlk ürün ve yayın | ⚪ | Doğrulanmış fırsat, gereken platform adaptörü, kalite ve yayın onayı |
| İlk gelir | ⚪ | Gerçek ödeme, katkı marjı, bakım yükü ve kurucu zamanı ölçümü |
| F6 Growth / Media MVP | ⚪ | Önce kaynaklı içerik ve lansman taslakları; otomatik yayın yok |
| F7 Yarı otonom operasyon | ⚪ | Güvenli portföy yönetimi, tekrarlanabilir ürün döngüsü, risk bazlı kararlar |

**K-048 (30 Kasım):** satış ve yayın amaçlı işler, yani F5 (ilk ürün ve yayın), ilk gelir, Ink Kit yan hattı ve F6/F7'nin satışa ya da yayına dönük kısımları, AUTONOMY-READY kabulüne ve ayrı bir ticari başlatma kararına dek askıda. Askıda olmayanlar: sentetik ve deneysel ürünlerle sistem kanıtı, F0 kapıları ve F7'nin güvenli yarı otonomi hazırlığı, Founder OS'un kendi yüzeyi (F1–F4). Kabul sırası ve ölçütler: [iki kuyruk ve AUTONOMY-READY](specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md).

Platform kapsamı: mobil, web, SaaS, Chrome eklentisi, API, otomasyon, geliştirici araçları ve medya. Her platformu önceden geliştirmek gerekmiyor. İlk ticari fikir seçilmedi; talep kanıtı önce gelir. Gelir modeli yalnız ürünü işletmek değildir: hazır uygulama, tasarım ve yeniden kullanılabilir varlık satışı da adaydır ve F4'te karşılaştırılır (K-027). Yeni yeteneklerde önce hazır çözüm aranır (K-028). SkorRota ve Elyanotes SDK aday/varlık olarak mevcut karar kayıtlarına tabidir.

## Bakım protokolü

- Bakım sorumlusu mimardır (kurucu kararı, 26 Kasım 2026 13:36; `KARARLAR.md` K-012). Her dilim kabulünde ve anlamlı durum değişikliğinde bu dosyayı bir belge PR'ında günceller; uygulayan kanıtı issue, PR ve rapora bırakır.
- Denetçi durumları kanıtla karşılaştırır; plan onayı ile uygulama kabulünü ayırır.
- ✅ yalnız geçerli kabul kriteri, kanıt ve gereken onay (güvenlik işinde denetçi ACCEPT ve birleşme: kurucu ya da Y-008) varsa konur; uygulama bitmiş ama kabul bekliyorsa 🔵.
- Diyagram ve tablo aynı durumu taşır; güncelleme tarihi, kaynak commit ve bağlantılar değişir. Yüzde ilerleme uydurulmaz.
- Bu dosya yeni yetki, yeni kapsam ya da güvenlik kapısını geçme onayı değildir. Kararlar için [KARARLAR.md](KARARLAR.md), yetkiler için [YETKILER.md](YETKILER.md), oturum devri için [MIMAR-DEVIR.md](MIMAR-DEVIR.md), operasyon için [Issues](https://github.com/aktasilyas/founder-os/issues) geçerlidir.
