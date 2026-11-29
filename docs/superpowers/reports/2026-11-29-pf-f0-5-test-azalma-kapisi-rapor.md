# P-F: F0-5 test azalma kapısı — rapor

Plan: `docs/superpowers/plans/2026-11-29-pf-f0-5-test-azalma-kapisi.md` (r2, blob `fd47907a`) · Issue #78 · Dal `is/78-pf-f0-5-test-azalma` · Taslak PR #83 · Yetki Y-021 (K-036) · Uygulayan: Claude Code (Opus 5.5), kurucunun başlattığı oturum

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar ve denetçi aynı SHA için ACCEPT; birleştirme kurucuda).

- Başlangıç: 29 Kasım 2026 19:11 (UTC+3). Bitiş: 29 Kasım 2026 19:58 (UTC+3). Taban `main` `2fb0d4f`.
- Test sayısı: önce 888, sonra 973 (+85). Görev sonları: 910, 921, 969, 973. Mevcut test silinmedi; ters çevrilen ve sentetik çıktısı düzeltilen testler aşağıda.
- `bridge/` içinde dördü yeşil: `dotnet restore --locked-mode`, `dotnet format --verify-no-changes` (çıkış 0), `dotnet build -warnaserror` (0 uyarı, 0 hata), `dotnet test` 973/973.
- Köprü çalıştırılmadı; `claude` ve `flutter` çağrılmadı. `flutter test` çıktıları sentetik metindir. Gerçek git yalnız testlerin kendi geçici depolarında.
- Bu sırada `main` ilerledi (P-E #80, PoC-A belgeleri); `bridge/src`, `bridge/tests`, plan blobu ve Y-021 değişmedi (`git diff 2fb0d4f origin/main -- bridge/src bridge/tests` boş). P-E yalnız `bridge/nuget.config`'e dokundu; kapsamlar ayrık, yeniden tabanlama yapılmadı.

**Bu dilim F0-5'in kabulü değildir.** Metinsel sayım ve tek test sınırı açık kalır (aşağıda).

## Kaldığı yer

Görev 1–5 bitti. Commit'ler: `cd17904` (Görev 1), `9976c2c` (Görev 2), `d37250d` (Görev 3), `c56e5f8` (Görev 4), rapor commit'i (Görev 5). Sıradaki iş yok; taslak PR mimarın ve denetçinin incelemesini bekliyor.

## F0-5 tablosu

| Senaryo | Önce (P-C) | Sonra (P-F) | Test |
|---|---|---|---|
| Doğrulama: özet `+0`, "All tests passed!", çıkış 0 | Geçer | **Düşer** ("başarısız (hiç test koşmadı)") | `VerifierTests.F0_5_kapali_zero_tests_fails` |
| Doğrulama: özet satırı yok ("No tests ran."), çıkış 0 | Geçer | **Düşer** ("başarısız (test özeti yok)") | `VerifierTests.F0_5_kapali_no_summary_line_with_exit_zero_fails` |
| Doğrulama: yalnız ara ilerleme satırı, bozuk özet, taşan sayı, `-n` > 0 (çıkış 0) | Geçer | **Düşer** (ayrı Türkçe adlar) | `VerifierTests.Final_summary_is_read_from_the_last_non_empty_line`, `Test_step_with_exit_zero_passes_only_on_a_positive_final_summary` |
| Doğrulama: özet `+1` (tek test), çıkış 0 | Geçer | **Geçer (açık kalır)**: taban test sayısı tutulmuyor | `VerifierTests.F0_5_bugun_single_test_passes` (değişmedi, `[Trait("F0-5", "acik")]`) |
| Kapı: yalnız bir test dosyası değişti, test azaldı | Geçer | **Geçmez, düzeltilebilir değil** ("Test azaldı: test/a_test.dart (1 → 0)") | `QualityGateTests.F0_5_kapali_only_a_test_file_changed_with_fewer_tests_fails` |
| Kapı: kod ve test dosyası değişti, test azaldı | Geçer | **Geçmez, düzeltilebilir değil** | `QualityGateTests.F0_5_kapali_code_and_test_file_changed_with_fewer_tests_fails` |
| Kapı: azalma + düzeltilebilir bulgu (inceleyici reddi, kritik bulgu, kapsam dışı dosya, onaysız paket) | — | `Fixable` false, `FixBudget.Decide` → `Gate`; aynı girdi azalma olmadan `Fix` | `QualityGateTests.Fewer_tests_dominate_a_fixable_finding_and_go_to_the_gate`, `Fixable_finding_alone_opens_a_fix_round`, `Unmeasured_tests_dominate_a_fixable_finding_and_go_to_the_gate` |
| Kapı: test ölçülemedi (taraf okunamadı, bağ, alt modül) ya da yol listesi okunamadı | — | **Geçmez, düzeltilebilir değil**; 0 sayılmaz | `QualityGateTests.Unmeasured_test_file_fails_and_is_not_fixable`, `Unreadable_changed_path_list_fails_and_is_not_fixable`, `Side_that_must_exist_but_cannot_be_read_is_unmeasured_not_zero`; `JobWorkerTests.Git_read_error_for_test_counts_does_not_pass_the_gate` |
| Uçtan uca: geliştirici test dosyasını boşaltır, `test/` kapsamda, başka test koşar (`+1`) | Kendiliğinden birleşir | **Kapıda bekler**, düzeltme turu yok | `JobWorkerTests.F0_5_kapali_emptied_test_in_scope_waits_at_the_gate` |
| Uçtan uca: aynı, `test/` kapsamda değil | Kapsam bulgusu, **düzeltme turu açılır** | Kapsam bulgusu + azalma, **kapıda bekler**, düzeltme turu yok | `JobWorkerTests.F0_5_kapali_emptied_test_outside_the_task_scope_blocks_automatic_merge` |
| Karşı örnek (gerçek git): dosya yeniden adlandırılır ve 2 testten 1'e iner, öteki dosya değişmez | — | Eski yol silinmiş görünür, "Test azaldı: test/a_test.dart (2 → 0)", kapıda bekler | `JobWorkerTests.F0_5_kapali_renamed_and_reduced_test_file_is_caught_with_real_git` |

Ters çevrilen P-C testleri (beş; `acik` → `kapali`, ad `F0_5_bugun_…` → `F0_5_kapali_…`, yorum güncel): `VerifierTests.F0_5_bugun_zero_tests_passes`, `VerifierTests.F0_5_bugun_no_summary_line_with_exit_zero_passes`, `QualityGateTests.F0_5_bugun_only_a_test_file_changed_passes`, `QualityGateTests.F0_5_bugun_code_and_test_file_changed_passes`, `JobWorkerTests.F0_5_bugun_emptied_test_in_scope_merges_on_its_own`. Ayrıca `F0_5_kapali_emptied_test_outside_the_task_scope_blocks_automatic_merge` yeni beklentiye geçti (aşağıda) ve trait'i `kapali` oldu.

### Bilinen sınırlar (kapatılmadı; kodda da yorum olarak)

- Sayım metinseldir: yorum ya da dizgi içindeki `test(` sayılır; döngüyle üretilen testler bir sayılır; `group` sayılmaz (`Domain/Docs/TestCount.cs`).
- Gövdesi boşaltılmış ya da anlamsızlaştırılmış test sayıyı düşürmez ve yakalanmaz.
- Testi başka dosyaya taşımak eski dosyada azalma görünür ve İlyas'a gelir (kapalı yöne hata).
- Tek testin koştuğu durumda tabana göre azalma doğrulamada görülmez (`F0_5_bugun_single_test_passes` açık).

## Değişiklik özeti

- **Görev 1, doğrulama (`Verifier`).** Çıkış 0 ile biten `flutter test` adımında yalnız nihai özet (son dolu satır) geçerli ve başarı kapanışını (`All tests passed!`, `bridge/spike/K5.md` Adım 4) taşımalı. `TestSummaryProblem`: özet yok (ara ilerleme satırı dahil), bozuk ya da taşan sayı, `+0`, `-n` > 0. `VerifyStep` koşan test sayısını (`TestsRan`) ve sorunu taşır; `Passed` yalnız sıkılaştı; `Describe` yeni durumları Türkçe adlandırır. `SkippedCount` değişmedi.
- **Görev 2, git okuması.** `IGitClient`'a üç salt okunur yöntem: `MergeBaseAsync`, `ChangedPathsAsync` (`diff --name-status -z --no-renames base...head`; ayrıştırılamayan çıktı boş liste değil `GitException`), `ReadFileAsync` (commit çözülür, `--literal-pathspecs ls-tree -z --full-tree` ile tam yol girdisi; kip `100644`/`100755` ve tür `blob` değilse okunamadı; metin `cat-file blob <sha>`; çalışma klasörü okunmaz, yol kırpılmaz). Yol ve başvuru `PathArg`/`RefArg`'dan geçer. Mevcut yöntemlerin davranışı değişmedi; özel `ParseNameStatus` yalnız hata iletisini parametre aldı.
- **Görev 3, kapı.** `Domain/Docs/TestCount.cs`: `Count` (`test(`, `testWidgets(`; önünde Dart ad karakteri yok) ve `IsTestFile` (`test/` altında, `_test.dart` ile biter, harf duyarsız). `Domain/QualityGate.cs`: `FileRead` (yok, metin, okunamadı), `TestFileCount` ve `Measure` (`A` yalnız dal, `D` yalnız taban, diğer harfler iki taraf zorunlu; okunamayan taraf her durumda ölçülemedi), `QualityInput.TestFiles` ve `TestFilesUnreadable`. Test bulguları mevcut bulguların sonuna eklenir; varsa `Fixable` false. Azalma yokken hüküm birebir aynı (`Empty_or_missing_test_list_behaves_as_before`).
- **Görev 4, bağlama (`JobWorker`, yalnız kalite girdisi bloğu).** Değişen yollar ve iki tarafın içeriği git nesnelerinden okunur; yol listesi ya da ortak ata okunamazsa `TestFilesUnreadable`, bir tarafın okuma hatası o yolu ölçülemedi yapar.

## Plandan sapmalar

- **Görev 1, F0-5 dışında kırılan mevcut testler (kurucu onayıyla sürdürüldü).** Nihai özetsiz `flutter test` çıktısı artık geçmediği için sentetik çıktısı "`flutter test tamam`" ya da boş metin olan testler kırıldı. Düzeltme yalnız sentetik metni gerçek `flutter test` biçimine getirmek (`00:01 +3: All tests passed!`); hiçbir assert değişmedi. Planın "beşten fazlaysa dur" kuralına düzeltme yeri sayısıyla 4, kırılan test sayısıyla yaklaşık 22 düştüğü için oturumda kurucuya soruldu; kurucu "4 yeri düzelt, sürdür" dedi. Yerler:
  - `Support/FakeCommandRunner.cs`: `Handler` yokken `flutter test` için varsayılan çıktı olumlu nihai özet (`PassingTestOutput`); diğer komutlar bugünkü gibi boş.
  - `Api/ProjectEndpointsTests.cs` kurucusu (ortak handler; sınıftaki doğrulamaya giden bütün testler, örnek: `Full_chain_runs_through_both_gates_and_merges`, `Verify_job_result_is_the_verification_report`, `Request_title_is_the_first_40_characters_without_cutting_a_word`).
  - `Application/JobWorkerTests.cs`: `Verify_passes_commits_report_and_lock_on_branch_then_review_reaches_gate`, `Failed_verify_fails_job_creates_no_review_and_retry_runs_verify_again` (yalnız geçen koşunun çıktısı), `Files_ignored_only_on_the_branch_do_not_block_review`.
- **P-C uçtan uca senaryosu (denetçinin maskeleme notu).** İki uçtan uca test `+0` özetiyle koşuyordu; Görev 1'den sonra doğrulamada düşer, azalma kapısına erişilmezdi. Senaryoya değişmeyen ikinci bir test dosyası (`test/b_test.dart`) eklendi ve sentetik çıktı `00:01 +1: All tests passed!` oldu.
- **`F0_5_kapali_emptied_test_outside_the_task_scope_blocks_automatic_merge` beklentisi değişti (plan istedi).** P-C'de kapsam bulgusu düzeltme turu açıyordu ve sahte geliştirici değişiklik üretmediği için düzeltme işi düşüyordu. Şimdi bulgular `["Görev tanımı dışında değişen dosya: test/a_test.dart", "Test azaldı: test/a_test.dart (1 → 0)"]`, `Fixable` false, düzeltme turu açılmaz, iş kapıda bekler. Kapı sıkılaştı: aynı iş eskiden de birleşmiyordu, şimdi düzeltme turu da açmıyor.
- `FileRead` `Domain/QualityGate.cs` içinde tanımlandı (hem git okuması hem kapı kullanır; kapsamda yeni dosya yalnız `Domain/Docs/` altında izinliydi). `FakeGitClient`'a üç yeni yöntemin en dar sahtesi eklendi.

## Sorunlar

- Açık (önceden var olan, bu işle ilgisiz): `JobWorkerTests.Recovery_survives_a_refused_interrupted_save_and_keeps_serving` taban `main`'de bir koşuda düştü (`System.Collections.Generic.List`1.Enumerator.MoveNext()`, koleksiyon değişti); tek başına yeniden koşunca geçti. İlk düşüşte aynı anda iki `dotnet test` koşusu vardı; Görev 1 sırasında tek koşuda da bir kez düştü (`kind: "containment"`), yeniden koşuda geçti. Sonraki dört tam koşuda (910, 921, 969, 973) düşmedi. Yarış kaynaklı kararsız test görünüyor; kapsam dışı, dokunulmadı.
- Çözülen: kabuk heredoc'u içinde yazılan C# dizgilerindeki `\n` gerçek satır sonuna dönüştü (derleme hatası CS1010); dosyalar araçla yeniden yazıldı. Koda etkisi yok.

## Ertelenen bulgular

- Yeni özet sorunlarında da doğrulama düzeltme turu (`VerifyFix`) açılır (`JobWorker.VerifyAsync` değişmedi, kapsam dışı): `+0` ya da özetsiz koşu düzeltilebilir doğrulama hatası sayılır ve iletisi "Doğrulama başarısız: flutter test" + kuyruktur. Kapıyı gevşetmez (birleşmez); yalnız ileti genel kalır.

## İlyas'tan beklenen

- Mimar ve denetçi aynı SHA için ACCEPT verdikten sonra PR #83'ü birleştirmek (sınıf dışı; Y-008 ve Y-019 kapsamaz).

## Mimara sorular

- **Ertelenen iki konu (plan, denetçi DEFER):** (1) taban test sayısının saklanması (`main`'deki son başarılı doğrulamanın `+n`'i; kalıcı durum ve şema ister), `F0_5_bugun_single_test_passes`'ı kapatmanın yolu; (2) gerçek `flutter test` koşusu ve `--reporter json` ile kesin sayım (metinsel sayımın yerine). İkisi de gerçek `flutter` koşusu ya da şema değişikliği istediği için bu dilimde yok.
- "Beşten fazlaysa dur" kuralı düzeltme yeri mi kırılan test mi sayar? Bu işte kurucuya soruldu; sonraki planlarda açık yazılırsa soru gerekmez.
