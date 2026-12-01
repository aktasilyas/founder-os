# DUR-T1a: Telefonda duruş teyidinin ölçüm testi

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (K-049: duruş ve kurucu kontrolü). Yalnız test yazar, yine de Y-030 rutin değildir: plan ve teslimde aynı SHA için denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017; başlatma Y-011 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/<no>-dur-t1a` |
| Rapor | `docs/superpowers/reports/2026-12-01-dur-t1a-durus-teyidi-olcumu-rapor.md` |
| Program | `docs/superpowers/plans/2026-12-01-autonomy-ready-programi.md` §3 (PR #206); AUTONOMY-READY spec §4 "Durdurma" |
| Bağımlılık | Yok. Mevcut DTO ve `FakeTeam` yeterli; yeni üretim sözleşmesi yok (MOCK-FIRST) |

## Beş satır

- **Sonuç:** Telefon bir işi "durdu" diye ancak köprü işi `cancelled` olarak bildirdikten sonra gösterir. İptal isteğinin kabul edilmesi, reddedilmesi ya da ağ hatası tek başına "durdu" göstermez. Bu davranış testle ölçülür.
- **Kural:** Ürün kodu değişmez. Kırmızı bir test düzeltilmez ve `skip` edilmez. Kırmızı kalır, raporda bulgu olarak yazılır ve uygulayıcı durur. Düzeltme DUR-T1b olarak ayrı plana gider.
- **Neden:** Spec §4 şunu ister: yalnız arayüz sinyali başarı sayılmaz, duruşun teyidi ayrıca ölçülür.
- **En küçük kanıt:** proje ayrıntı ekranında ve proje listesinde aşağıdaki dört vaka.
- **Kapsam dışı:** ürün kodu, köprü, global ya da proje durdurma (F0-6 sözleşmesi), süreç ağacının kapanması (F0-6 ölçümü), cihaz, gerçek köprü.

## Bugünkü kod (salt okunur tarama, `aecd2dd`)

- **İptal akışı:**
  1. `project_detail_screen.dart` menüdeki "İşi iptal et" seçeneğini onaylatır.
  2. Ardından `ProjectDetailNotifier.cancel()` çağrılır, bu da `TeamGateway.cancel(jobId)` → `POST /api/jobs/{id}/cancel` isteğini yapar.
  3. İstek başarılı olunca `_run` durumu `reload()` ile köprüden yeniden yükler. `_handle` yalnız `done` metni verilmişse bildirim gösterir; iptalde bu metin verilmiyor.
- **"Durdu" gösterimi:** iş durumu `TeamJobStatus.cancelled` olduğunda `team_board`, `office_state` ve `feature_progress` üzerinden ortaya çıkar; metni `teamPhaseStopped`'dır.
- **Test desteği:** `test/support/fake_team.dart` (`cancelCalls`) ve `test/support/app_harness.dart`.

## Vakalar

Hepsi `FakeTeam` ile ve sentetik bir projede yürür. Başlangıçta proje `develop` aşamasındadır ve iş `running` durumundadır.

| # | Vaka | Beklenen |
|---|---|---|
| D1 | İptal isteği başarılı, ama köprü yeniden yüklemede işi hâlâ `running` döndürüyor | "Durduruldu" görünmez; iş koşuyor görünür; `cancelCalls` = [iş] |
| D2 | Ardından köprü işi `cancelled` döndürüyor (sonraki yenileme ya da olay) | "Durduruldu" yalnız şimdi görünür; ayrıntı ekranı ve proje listesi aynı durumu gösterir |
| D3 | İptal isteği köprüce reddediliyor (`Rejected`) | Hata gösterilir; "Durduruldu" görünmez; durum köprüden yeniden yüklenir |
| D4 | Ağ hatası ya da zaman aşımı | Hata gösterilir; "Durduruldu" görünmez; iş durumu değişmez |
| P1 | Pozitif kontrol: iş baştan `cancelled` | "Durduruldu" görünür |

Testin bir vakayı kurmak için `FakeTeam`'e küçük bir yardımcı eklemesi gerekirse, bu yalnız `test/support/` altında yapılır ve var olan testlerin davranışı değişmez.

## Yazma kapsamı

- Yeni dosya: `mobile/test/presentation/team/stop_confirmation_test.dart`.
- Gerekirse: `mobile/test/support/fake_team.dart`, yalnız ekleme.
- Rapor dosyası.

## Görevler

1. Vakaları yaz ve koş. Kırmızı çıkan vakayı bulgu olarak raporla.
2. Teslim denetimleri: `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze` ve `flutter test`. Test sayısı önce ve sonra yazılır.

## Kabul

- Beş vaka var ve her biri yukarıdaki beklentiyi sınıyor. Her kırmızı vaka bulgu olarak raporlanmış.
- Ürün kodunda fark yok. Var olan testler aynı sayıda geçiyor.
- Mimar testleri kendi kopyasında koşuyor ve örneklem mutasyon yapıyor: telefona iyimser "durdu" yazdırılınca D1 kırmızıya dönmeli.
- Denetçi aynı SHA için ACCEPT veriyor.
