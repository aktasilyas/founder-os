# K2b köprü düzeltmeleri — rapor

## Durum
Sürüyor.

## Kaldığı yer
- Son biten görev: Görev 1 (`verify` aşaması), commit `feat(bridge): verify stage runs analyze and tests before review`.
- Sıradaki görev: Görev 2 (ret olayları, commit kimliği, kirli ağaçta yeniden deneme).
- Yarım kalan iş: yok.

## Görev 1 notları
- Kırmızı adım: yeni geçişler ve testler yazıldıktan sonra 9 test düştü (geçiş tablosu, zincir, geçiş sürümü, tam zincir); kod yazıldıktan sonra 377 test yeşil.
- `Verifier` komutları `ICommandRunner` ile koşar; gerçeklemesi `ProcessCommandRunner` (kabuksuz, stdout+stderr birleşik, `ChildProcessJob`'a eklenir, ad PATH'te `.exe` → `.bat` → `.cmd` sırasıyla çözülür; `flutter` Windows'ta `flutter.bat`). Çocuk sürecin ortamı `ClaudeCliRunner.SanitizeEnvironment` ile temizlenir.
- İşçi akışı: geliştirme dalına geç → komutlar → her komut için `tool` olayı (`flutter test: geçti` / `flutter test: başarısız (çıkış 1)`) → `cikti/dogrulama.md` → `chore: dogrulama` (dalda) → `main`'e dön. Geçerse `Done` (sonuç = rapor), kalırsa `Failed` ("Doğrulama başarısız: <komut>\n<son 40 satır, en çok 1500 karakter>"). `pubspec.yaml` yoksa `message` olayı "Doğrulama komutu tanımlı değil; testler koşulmadı." ve `Done`.
- Şema v3: `jobs.stage` CHECK'ine `verify` (tablo yeniden kurulur, rowid korunur), `projects.archived_at INTEGER NULL`. v1 → v2 → v3 tek transaction'da sırayla. Fixture: `Fixtures/bridge-v2.db` (K2 `Schema.sql` + `bridge-v2-data.sql`, Python `sqlite3` ile üretildi).
- Sözleşmesi değişen mevcut testler: `PipelineTests` (6 aşama, 48 çift), `PipelineServiceTests` (Develop+Done→Verify, Verify+Done→Review), `JobWorkerTests` (tam zincir commit listesine `chore: dogrulama`, aşama listelerine `Verify`), `ProjectEndpointsTests` (tam zincir `verify` aşamasını ve `kopru`'nun üç doğrulama olayını görür; `pubspec.lock` ve `cikti/dogrulama.md` `main`'e birleşir), `MigrationTests` (sürüm 3; "yeni sürüm reddedilir" testi 4 ile).
- README'nin aşama tablosuna `verify` satırı eklendi.

## Plandan sapmalar
- Doğrulama bittikten sonra (geçse de kalsa da) köprü `main`'e döner; inceleme dalı kendisi açar. Neden: başarısız doğrulamadan sonra proje geliştirme dalında kalmasın, `retry` ve sonraki aşamalar `main`'den başlasın.
- Açılış kurtarması: köprü doğrulamanın ortasında ölürse, geliştirmede olduğu gibi dal değişiklikleri `wip` commit'iyle saklanır ve `main`'e dönülür (planda yoktu; aksi hâlde `pubspec.lock` gibi değişiklikler ağacı kirli bırakıp `retry`'ı düşürürdü).
- `ProjectScaffolderTests.Repository_is_on_main_with_one_clean_skeleton_commit_and_no_remote` K2b'den önce de kırmızıydı: mimar `a330705`'te `templates/proje/.gitattributes` ekledi, test güncellenmemişti. Beklenen dosya listesine `.gitattributes` eklendi.

## Sorunlar
- Çözüldü: Git Bash heredoc'larında `\b`, `\n` kaçışları bozuldu; düzenleme betikleri dosyaya yazılıp çalıştırıldı.

## Ertelenen bulgular
Yok.

## İlyas'tan beklenen
Şimdilik yok.

## Mimara sorular
Yok.
