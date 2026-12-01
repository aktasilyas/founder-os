# F0-5a · Doğrulama tabanı ve SHA kanıt matrisi (#208)

## Durum

Bitti — İlyas'ın kabulünü bekliyor. Teslimde aynı uçta bağımsız denetçi incelemesi gerekiyor.

## Kaldığı yer

- Üç plan maddesi tamamlandı. Test edilen tam SHA ve uygulama tabanı `2b892200f3196590897d24f9646716e7bb6d0c6b`.
- Onaylı plan commit'i `063c0098607ce1bc51ec2af92a35b25a188c9814`, plan blob'u `a9bfd4a128526b2f46f328f313bee8890495cceb`, bağımsız plan birleşmesi `6e875af29dd2c48cacae22acb63ac53e40e39a03`. [Issue #208](https://github.com/aktasilyas/founder-os/issues/208) · [Plan PR #211](https://github.com/aktasilyas/founder-os/pull/211)
- Teslim dalı `is/208-f0-5a-dogrulama-taban-sahitligi`. Dalın rapor commit'i test edilen tabandan ayrıdır. Ölçüm aşağıdaki tam test SHA'sına aittir. Sıradaki adım, rapor farkının bağımsız incelemesi ve teslim ucu için doğrulama.

## Denetimler

Codex Cloud `founder-os`, Debian 13.7 x86_64, .NET SDK `10.0.404`, çalışma zamanı `10.0.15`. Dört komut onaylı SHA'nın temiz iş ağacında, `bridge/` içinden çalıştırıldı. Restore için boş ve yazılabilir bir geçici NuGet HTTP önbelleği kullanıldı.

| Komut | Gözlenen sonuç |
|---|---|
| `dotnet restore --locked-mode -warnaserror` | İki proje restore edildi, çıkış 0. |
| `dotnet format --verify-no-changes --no-restore` | Geçti, çıkış 0. |
| `dotnet build --no-restore -warnaserror` | Geçti, 0 uyarı, 0 hata. |
| `dotnet test --no-build --no-restore --filter FullyQualifiedName~VerifierTests` | 44 geçti, 0 başarısız, 0 atlandı. Çıkış 0. |

Aynı filtre `--logger 'console;verbosity=normal'` ile de çalıştırıldı. Vaka adları ve parametreler çıktıda doğrulandı. Sonuç yine 44 geçti, 0 başarısız, 0 atlandı.

## A55 · Verifier sonuç matrisi

Yukarıdaki sayılar çalıştırılan .NET testlerine aittir. Aşağıdaki Flutter çıkış kodları ve çıktı metinleri test girdileridir. APK sütunu `FakeCommandRunner` üzerindeki `flutter build apk --debug` çağrısını gösterir. Aksi belirtilmedikçe girdiler `flutter test` için sahte çıkış 0 ile verildi. [Aynı SHA'daki VerifierTests](https://github.com/aktasilyas/founder-os/blob/2b892200f3196590897d24f9646716e7bb6d0c6b/bridge/tests/FounderOs.Bridge.Tests/Application/VerifierTests.cs)

| Vaka ve mevcut test | Girdi | Gözlenen Verifier sonucu | APK çağrısı | Kanıt türü |
|---|---|---|---|---|
| Sıfır test · `F0_5_kapali_zero_tests_fails` | `00:00 +0: All tests passed!` | Başarısız, `NoTests`. | Yok. | Sentetik, sahte çalıştırıcı |
| Tek test · `F0_5_bugun_single_test_passes` | `00:01 +1: All tests passed!` | Geçti, skip 0. **A55 açık.** Bir testin bildirilmesi bugün yeterli ve güvenilir tabanla karşılaştırma yapılmıyor. | Var, mevcut test sırasından. | Sentetik, sahte çalıştırıcı |
| Nihai özet yok · `F0_5_kapali_no_summary_line_with_exit_zero_fails` | `No tests ran.` | Başarısız, `Missing`. | Yok. | Sentetik, sahte çalıştırıcı |
| Özetten sonra dolu satır · `Non_summary_line_after_positive_summary_stops_before_apk` | `+3` başarı özetini izleyen uyarı veya ilerleme satırı | İki vakada da son dolu satırdan `Missing`, koşan test sayısı boş. | Yok, çağrı dizisi doğrulandı. | Sentetik, sahte çalıştırıcı |
| Skip · `Skipped_tests_are_counted_and_fail_the_report` | `00:02 +5 ~1: All tests passed!` ve sonda boş satır | Başarısız, skip 1, üç adım kaydedildi. | Yok. | Sentetik, sahte çalıştırıcı |
| Skip yok ve pozitif sayı · `No_skipped_tests_passes_with_zero`, `Positive_summary_counts_the_tests_that_ran` | `+5` ve `+3` başarı özetleri | Geçti. İlk test skip 0'ı, ikinci test `TestsRan = 3` değerini doğruladı. | Var, ikinci testte son adım da incelendi. | Sentetik, sahte çalıştırıcı |
| Skip ve başarısız test · `Final_summary_preserves_skip_and_failure_counts_and_stops_before_apk` | `00:02 +3 ~1 -2: Some tests failed.` | Başarısız, `Failures`. Sayaçlar 3 koşan, 1 atlanan, 2 başarısız olarak rapora yansıdı. | Yok, çağrı dizisi doğrulandı. | Sentetik, sahte çalıştırıcı |
| APK'ye geçiş · `Final_summary_with_crlf_and_trailing_blank_lines_runs_apk_once`, `All_four_pass_in_order` | `+3` başarı özeti, CRLF ve sonda boş satırlar veya varsayılan başarılı yanıtlar | Dört adım sırasıyla geçti. | Var, tam bir kez. | Sentetik, sahte çalıştırıcı |
| APK hatası · `Failed_build_fails_verification_and_appears_in_the_report`, `Build_timeout_is_exit_minus_one_and_fails` | Başarılı sahte testten sonra APK çıkış 1 veya `TimeoutException` | Doğrulama başarısız. APK hata çıktısı veya zaman aşımı ve çıkış -1 kaydedildi. | Var, adım başarısız. | Sentetik, sahte çalıştırıcı |
| Çıkış kodu · `Test_step_with_exit_one_still_fails_on_exit_code` | `+3` başarı özeti ve `flutter test` çıkış 1 | Başarısız. Çıkış 1 raporlandı. | Yok, çağrı listesi doğrulandı. | Sentetik, sahte çalıştırıcı |
| Özet ve adım tablosu · `Test_step_with_exit_zero_passes_only_on_a_positive_final_summary` | Pozitif, sıfır, atlanan, başarısız, boş, yalnız ilerleme, bozuk veya taşan sayılı özet | Sekiz girdiden yalnız pozitif ve sorunsuz nihai özet geçti. Diğerlerinin hata açıklamaları doğrulandı. | Geçen girdide var. Diğerlerinde yok. | Sentetik, sahte çalıştırıcı |
| Saf ayrıştırma · `Final_summary_is_read_from_the_last_non_empty_line`, `Skipped_count_comes_from_the_last_non_empty_line` | Farklı son satırlar, ara satır sayaçları ve sonda boş satırlar | 12 özet ve 4 skip girdisinin durum ve sayaç doğrulamaları geçti. | Bu yöntemler komut çağırmaz. | Sentetik, doğrudan metin girdisi |

`Without_pubspec_nothing_runs`, `Failed_analyze_stops_before_test` ve `Timeout_is_exit_minus_one_and_fails` sırasıyla `pubspec.yaml` yokluğunu, analiz çıkış 1'i ve paket alma zaman aşımını ölçtü. Üç vakada da APK'ye ulaşılmadı. `Tail_keeps_last_40_lines` 100 satırlık girdiden son 40 satırı, `On_step_is_called_after_each_step_in_order` dört başarılı komutun bildirim sırasını, `Cancellation_propagates` bekleyen sahte komuta verilen iptalin yayılmasını doğruladı. Bu testler de sahte çalıştırıcı kullandı.

## Açık kanıtlar

| Kanıt | Bu koşunun sınırı |
|---|---|
| Yapılandırılmış gerçek Flutter çıktısı | Mevcut Verifier son dolu metin satırını ayrıştırıyor. `flutter test --reporter json` koşusu ve aynı SHA'ya bağlı yapılandırılmış çıktı kaydı eksik. Özet sonrası uyarı davranışı sentetik girdilerle ölçüldü. |
| Güvenilir taban test sayısı | Taban SHA'sına ait güvenilir Flutter test sayısı ve adayın aynı ölçütle karşılaştırılması eksik. `+1` girdisi kabul ediliyor. |
| Gerçek APK | Flutter/Gradle derleme sonucu ve aynı SHA'ya bağlı APK artefaktı eksik. Sahte çağrı kaydı yalnız adımın çağrılıp çağrılmadığını gösteriyor. |
| Gerçek SHA kapısı | Test, bağımsız inceleme ve aday ucu doğrulayan canlı birleştirme akışı için kanıt eksik. Aşağıdaki örnekler belge üzerindeki eşleşme denetimidir. |

## A56 · SHA eşleşme örnekleri

Tablodaki değerler örnekleme içindir. `2b892200f3196590897d24f9646716e7bb6d0c6b` bu raporda gerçekten test edilen tabandır. `1e4c35cacad5d79386f7aa4e31357814db59d796` önceki hazırlık kaydındaki SHA'dır. İnceleme ve aday uç sütunları varsayımsaldır.

| Vaka | Test edilen SHA | İncelenen SHA | Aday uç SHA | Aday için kanıt |
|---|---|---|---|---|
| Tam eşleşme | `2b892200f3196590897d24f9646716e7bb6d0c6b` | `2b892200f3196590897d24f9646716e7bb6d0c6b` | `2b892200f3196590897d24f9646716e7bb6d0c6b` | Üç kayıt aynı adayı gösterir. |
| Eski test | `1e4c35cacad5d79386f7aa4e31357814db59d796` | `2b892200f3196590897d24f9646716e7bb6d0c6b` | `2b892200f3196590897d24f9646716e7bb6d0c6b` | Aday uç için eşleşen doğrulama kanıtı yok. |
| Eski inceleme | `2b892200f3196590897d24f9646716e7bb6d0c6b` | `1e4c35cacad5d79386f7aa4e31357814db59d796` | `2b892200f3196590897d24f9646716e7bb6d0c6b` | Aday uç için eşleşen doğrulama kanıtı yok. |
| Aday uç değişmiş | `1e4c35cacad5d79386f7aa4e31357814db59d796` | `1e4c35cacad5d79386f7aa4e31357814db59d796` | `2b892200f3196590897d24f9646716e7bb6d0c6b` | İki eski kayıt birbiriyle eşleşiyor. Aday uç için doğrulama kanıtı yok. |
| İnceleme SHA'sı eksik | `2b892200f3196590897d24f9646716e7bb6d0c6b` | Eksik | `2b892200f3196590897d24f9646716e7bb6d0c6b` | Üçlü eşleşme kurulamıyor. Aday uç için doğrulama kanıtı yok. |

## Plandan sapmalar

Plan dört denetim komutuyla uygulandı.

## Sorunlar

VSTest, `VSTEST_ARTIFACTS_DIRECTORY` tanımlı olmadığı için geçici dizin kullandığını bildirdi. Koşu çıkış 0 ile tamamlandı.

## Ertelenen bulgular

A55 ve A56'nın açık kanıtları yukarıda kayıtlı. Gerçek Flutter/APK koşusu, birleştirme kapısı ve F0-5/P0 kabulü ayrı işlere bağlı.

## İlyas'tan beklenen

Bağımsız teslim incelemesinden sonra kabul.

## Mimara sorular

Açık soru yok.
