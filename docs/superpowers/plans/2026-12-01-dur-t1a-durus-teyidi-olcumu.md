# DUR-T1a: Telefonda iş iptal teyidinin ölçüm testi

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (K-049: duruş ve kurucu kontrolü). Yalnız test yazar, yine de Y-030 rutin değildir: plan ve teslimde aynı SHA için denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017; başlatma Y-011 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/<no>-dur-t1a` |
| Rapor | `docs/superpowers/reports/2026-12-01-dur-t1a-durus-teyidi-olcumu-rapor.md` |
| Program | `docs/superpowers/plans/2026-12-01-autonomy-ready-programi.md` §3 (PR #206); AUTONOMY-READY spec §4 "Durdurma" |
| Bağımlılık | Yok. Mevcut DTO ve `FakeTeamGateway` yeterli; yeni üretim sözleşmesi yok (MOCK-FIRST) |
| Sürüm | R1: denetçi CHALLENGE'ı (PR #207, yorum 7308841508) işlendi. Ölçülen şey "proje durdu" değil, **iş iptal teyidi**dir |

## Beş satır

- **Sonuç:** Telefon bir işi "iptal edildi" diye ancak köprüden yeniden okunan durum işi `cancelled` gösterdikten sonra gösterir. İptal isteğinin beklemesi, kabul edilmesi (ACK), reddedilmesi ya da ağ hatası tek başına iptal göstermez. Bu davranış testle ölçülür.
- **Kural:** Ürün kodu değişmez. Kırmızı bir test düzeltilmez ve `skip` edilmez. Kırmızı kalır, raporda bulgu olarak yazılır ve uygulayıcı durur. Düzeltme DUR-T1b olarak ayrı plana gider.
- **Neden:** Spec §4 şunu ister: yalnız arayüz sinyali başarı sayılmaz, teyit ayrıca ölçülür.
- **En küçük kanıt:** proje ayrıntı ekranında ve proje listesinde aşağıdaki altı vaka.
- **Kapsam dışı:** ürün kodu, köprü, ortak sözleşme; projenin durması (`stopped` fazı), global ya da proje durdurma ve süreç ağacının 5 saniye içinde kapanması (ayrı F0-6 kapısı); cihaz, gerçek köprü.

## İki ayrı anlam (karıştırılmaz)

| Anlam | Köprüdeki kaynak | Telefonda görünen |
|---|---|---|
| **İş iptal teyidi** (bu planın konusu) | İş `Cancelled` → proje fazı **`Failed`** | İş "takıldı" durumunda; takıldı kartında `failureCancelled` ("İş iptal edildi."); liste `failed` fazını gösterir |
| **Proje durdu** (bu planın dışında) | İş `Rejected` → proje fazı `Stopped` | `teamPhaseStopped` ("Durduruldu") ve sonuç kartı |

Kaynak: `bridge/src/FounderOs.Bridge/Domain/Project.cs` (`ProjectPhases`: `Failed or Cancelled => Failed`, `Rejected => Stopped`). Köprü bu planda yalnız okunur.

## Bugünkü kod (salt okunur tarama, `aecd2dd`)

- **İptal akışı:**
  1. `project_detail_screen.dart` menüdeki "İşi iptal et" seçeneğini onaylatır.
  2. Ardından `ProjectDetailNotifier.cancel()` çağrılır, bu da `TeamGateway.cancel(jobId)` → `POST /api/jobs/{id}/cancel` isteğini yapar.
  3. `_run` istekten sonra durumu `reload()` ile köprüden yeniden okur. `_handle` yalnız `done` metni verilmişse bildirim gösterir; iptalde bu metin verilmiyor.
- **İptal edilmiş işin gösterimi:** `TeamJobStatus.cancelled`, `team_board`, `office_state` ve `feature_progress` içinde "takıldı" sayılır. `failure_card.dart` içindeki `failureText` bu durumda `failureCancelled` döndürür. `TeamProjectSummary.phase` köprüden gelir ve iptalde `failed`'dir.
- **Test desteği:** `test/support/fake_team.dart` (`cancelCalls`, `getCalls`, `actionGate`, `actionFailures`) ve `test/support/app_harness.dart`.

## Fikstür kuralı

- Fikstürler gerçek üreticinin DTO'suna uyar: iş `cancelled` ise proje fazı `failed`'dir. İş `cancelled` + faz `stopped` birleşimi köprünün üretmediği bir durumdur ve hiçbir vakada kurulmaz.
- Teyit, tek başına bir olayla değil, **yeniden okunan durumla** ölçülür: iptal metni görünmeden önce `getCalls` artmış olmalıdır.

## Vakalar

Hepsi `FakeTeamGateway` ile ve sentetik bir projede yürür. Başlangıçta proje `working` fazında, `develop` aşamasındadır ve iş `running` durumundadır.

| # | Vaka | Beklenen |
|---|---|---|
| D1a | İptal isteği gönderildi, yanıt bekliyor (`actionGate` tamamlanmadı) | İptal metni görünmez; iş koşuyor görünür; `cancelCalls` = [iş] |
| D1b | İstek kabul edildi (ACK), yeniden okunan durumda iş hâlâ `running` | İptal metni görünmez; iş koşuyor görünür; faz `working`; `getCalls` arttı |
| D2 | Ardından köprünün durumu iş `cancelled` + faz `failed` oldu ve durum yeniden okundu | `failureCancelled` yalnız şimdi görünür; liste `failed` fazını gösterir; ayrıntı ve liste aynı durumdadır; `teamPhaseStopped` hiçbir yerde görünmez |
| D3 | İptal isteği köprüce reddediliyor (`Rejected`) | Hata gösterilir; iptal metni ve iyimser başarı yok; durum köprüden yeniden okunur |
| D4 | Ağ hatası ya da zaman aşımı | Hata gösterilir; iptal metni ve iyimser başarı yok; iş durumu değişmez |
| P1 | Pozitif kontrol: iş baştan `cancelled`, faz `failed` | `failureCancelled` görünür; liste `failed` fazını gösterir |

Testin bir vakayı kurmak için `FakeTeamGateway`'e küçük bir yardımcı eklemesi gerekirse, bu yalnız `test/support/` altında yapılır ve var olan testlerin davranışı değişmez.

## Eksik davranış kaydı

Ürün hedefi, iptal edilen iş için ayrı bir "durdu teyidi" (örneğin açık bir bildirim ya da ayrı durum) göstermekse ve bugünkü kod bunu yapmıyorsa, bu eksik yanlış fikstürle yeşile çevrilmez. Uygulayıcı bugünkü davranışı olduğu gibi ölçer ve eksiği raporun "Ertelenen bulgular" bölümüne yazar: ne beklenirdi, bugün ne görünüyor, hangi vaka gösterdi. Karar ve düzeltme DUR-T1b'nin konusudur.

## Yazma kapsamı

- Yeni dosya: `mobile/test/presentation/team/stop_confirmation_test.dart`.
- Gerekirse: `mobile/test/support/fake_team.dart`, yalnız ekleme.
- Rapor dosyası.

## Görevler

1. Vakaları yaz ve koş. Kırmızı çıkan vakayı bulgu olarak raporla.
2. Teslim denetimleri: `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze` ve `flutter test`. Test sayısı önce ve sonra yazılır.

## Kabul

- Altı vaka var ve her biri yukarıdaki beklentiyi sınıyor. Her kırmızı vaka bulgu olarak raporlanmış; eksik davranış kaydı yazılmış (yoksa "yok" denmiş).
- Hiçbir fikstür iş `cancelled` + faz `stopped` kurmuyor.
- Ürün kodunda, köprüde ve ortak sözleşmede fark yok. Var olan testler aynı sayıda geçiyor.
- Mimar testleri kendi kopyasında koşuyor ve örneklem mutasyon yapıyor: telefona ACK üzerine iyimser iptal metni yazdırılınca D1b kırmızıya dönmeli; iptalde yeniden okuma kaldırılınca D2 kırmızıya dönmeli.
- Denetçi aynı SHA için ACCEPT veriyor.
