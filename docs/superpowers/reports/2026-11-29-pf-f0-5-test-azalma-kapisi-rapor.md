# P-F: F0-5 test azalma kapısı — rapor

Plan: `docs/superpowers/plans/2026-11-29-pf-f0-5-test-azalma-kapisi.md` (r2, blob `fd47907a`) · Issue #78 · Dal `is/78-pf-f0-5-test-azalma` · Yetki Y-021 (K-036) · Uygulayan: Claude Code (Opus 5.5), kurucunun başlattığı oturum

## Durum

Sürüyor.

- Başlangıç: 29 Kasım 2026 19:11 (UTC+3). Taban `main` `2fb0d4f`.
- Test sayısı: önce 888. Görev 1 sonrası 910, Görev 2 sonrası 921, Görev 3 sonrası 969, Görev 4 sonrası 973.
- Köprü çalıştırılmadı; `claude` ve `flutter` çağrılmadı. `flutter test` çıktıları sentetik metindir.

## Kaldığı yer

Görev 1 (`cd17904`), Görev 2 (`9976c2c`), Görev 3 (`d37250d`) ve Görev 4 bitti. Sıradaki: Görev 5 (teslim).

## Plandan sapmalar

- **Görev 1, F0-5 dışında kırılan mevcut testler (kurucu onayıyla sürdürüldü).** Nihai özetsiz `flutter test` çıktısı artık geçmediği için sentetik çıktısı "`flutter test tamam`" ya da boş metin olan testler kırıldı. Düzeltme yalnız sentetik metni gerçek `flutter test` biçimine getirmek (`00:01 +3: All tests passed!`); hiçbir assert değişmedi. Planın "beşten fazlaysa dur" kuralına düzeltme yeri sayısıyla 4, kırılan test sayısıyla yaklaşık 22 düştüğü için oturumda kurucuya soruldu; kurucu "4 yeri düzelt, sürdür" dedi. Yerler:
  - `Support/FakeCommandRunner.cs`: `Handler` yokken `flutter test` için varsayılan çıktı olumlu nihai özet (`PassingTestOutput`); diğer komutlar bugünkü gibi boş.
  - `Api/ProjectEndpointsTests.cs` kurucusu (ortak handler; sınıftaki doğrulamaya giden bütün testler, örnek: `Full_chain_runs_through_both_gates_and_merges`, `Verify_job_result_is_the_verification_report`, `Request_title_is_the_first_40_characters_without_cutting_a_word`).
  - `Application/JobWorkerTests.cs`: `Verify_passes_commits_report_and_lock_on_branch_then_review_reaches_gate`, `Failed_verify_fails_job_creates_no_review_and_retry_runs_verify_again` (yalnız geçen koşunun çıktısı), `Files_ignored_only_on_the_branch_do_not_block_review`.
- **Görev 1, P-C uçtan uca testlerinin sentetik çıktısı.** `F0_5_bugun_emptied_test_in_scope_merges_on_its_own` ve `F0_5_kapali_emptied_test_outside_the_task_scope_blocks_automatic_merge` `+0` özetiyle koşuyordu; Görev 1'den sonra doğrulamada düşerlerdi ve azalma kapısına hiç erişilmezdi (denetçinin maskeleme notu). Çıktıları `00:01 +1: All tests passed!` yapıldı (başka bir test koşar); beklentileri Görev 4'te değişir.

- **Görev 2, okuma yöntemleri.** `IGitClient`'a üç salt okunur yöntem eklendi: `MergeBaseAsync`, `ChangedPathsAsync` (`diff --name-status -z --no-renames base...head`), `ReadFileAsync` (commit çözülür, `--literal-pathspecs ls-tree -z --full-tree` ile tam yol girdisi, kip `100644`/`100755` ve tür `blob` değilse okunamadı; metin `cat-file blob <sha>`). Mevcut yöntemlerin davranışı değişmedi; özel `ParseNameStatus` yalnız hata iletisini parametre alır (aşamalı liste için ileti aynı). `FileRead` (yok, metin, okunamadı) `Domain/QualityGate.cs` içinde: hem git okuması hem kapı kullanır. `FakeGitClient`'a aynı üç yöntemin en dar sahtesi eklendi.

- **Görev 3, kapı.** Sayım `Domain/Docs/TestCount.cs` (`test(` ve `testWidgets(`, öncesinde Dart ad karakteri yok; `IsTestFile`: `test/` altında, `_test.dart` ile biter, harf duyarsız). `QualityInput` iki alan aldı: `TestFiles` (yol, taban ve dal sayısı; null = ölçülemedi) ve `TestFilesUnreadable` (yol listesi bütünüyle okunamadı → `Test sayısı ölçülemedi: değişen dosya listesi okunamadı.`). Var olması gereken tarafın kuralı `TestFileCount.Measure`'da (saf): `A` yalnız dal, `D` yalnız taban, diğer harfler iki taraf; okunamayan taraf her durumda ölçülemedi. Test bulguları mevcut bulguların sonuna eklenir; varsa `Fixable` false (`fixable && testIssues.Count == 0`), mevcut bulgu mantığı değişmedi.

## Sorunlar

- Açık (önceden var olan, bu işle ilgisiz): `JobWorkerTests.Recovery_survives_a_refused_interrupted_save_and_keeps_serving` taban `main`'de bir koşuda düştü (`System.Collections.Generic.List`1.Enumerator.MoveNext()`, koleksiyon değişti), aynı test tek başına yeniden koşunca geçti. İlk düşüşte aynı anda iki `dotnet test` koşusu vardı; Görev 1 sırasında tek koşuda da bir kez düştü (`kind: "containment"`), yeniden koşuda 910/910 geçti. Yarış kaynaklı kararsız test görünüyor; bu işin kapsamında değil, dokunulmadı.

## Ertelenen bulgular

—

## İlyas'tan beklenen

—

## Mimara sorular

—
