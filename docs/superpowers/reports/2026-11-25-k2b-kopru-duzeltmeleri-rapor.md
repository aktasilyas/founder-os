# K2b köprü düzeltmeleri — rapor

## Durum
Sürüyor.

## Kaldığı yer
- Son biten görev: Görev 2 (ret olayları, commit kimliği, kirli ağaçta yeniden deneme), commit `fix(bridge): denial events, bridge commit identity, retry guard`. Görev 1: `a202722`.
- Sıradaki görev: Görev 3 (projeyi arşivleme).
- Yarım kalan iş: yok.

## Görev 1 notları
- Kırmızı adım: yeni geçişler ve testler yazıldıktan sonra 9 test düştü (geçiş tablosu, zincir, geçiş sürümü, tam zincir); kod yazıldıktan sonra 377 test yeşil.
- `Verifier` komutları `ICommandRunner` ile koşar; gerçeklemesi `ProcessCommandRunner` (kabuksuz, stdout+stderr birleşik, `ChildProcessJob`'a eklenir, ad PATH'te `.exe` → `.bat` → `.cmd` sırasıyla çözülür; `flutter` Windows'ta `flutter.bat`). Çocuk sürecin ortamı `ClaudeCliRunner.SanitizeEnvironment` ile temizlenir.
- İşçi akışı: geliştirme dalına geç → komutlar → her komut için `tool` olayı (`flutter test: geçti` / `flutter test: başarısız (çıkış 1)`) → `cikti/dogrulama.md` → `chore: dogrulama` (dalda) → `main`'e dön. Geçerse `Done` (sonuç = rapor), kalırsa `Failed` ("Doğrulama başarısız: <komut>\n<son 40 satır, en çok 1500 karakter>"). `pubspec.yaml` yoksa `message` olayı "Doğrulama komutu tanımlı değil; testler koşulmadı." ve `Done`.
- Şema v3: `jobs.stage` CHECK'ine `verify` (tablo yeniden kurulur, rowid korunur), `projects.archived_at INTEGER NULL`. v1 → v2 → v3 tek transaction'da sırayla. Fixture: `Fixtures/bridge-v2.db` (K2 `Schema.sql` + `bridge-v2-data.sql`, Python `sqlite3` ile üretildi).
- Sözleşmesi değişen mevcut testler: `PipelineTests` (6 aşama, 48 çift), `PipelineServiceTests` (Develop+Done→Verify, Verify+Done→Review), `JobWorkerTests` (tam zincir commit listesine `chore: dogrulama`, aşama listelerine `Verify`), `ProjectEndpointsTests` (tam zincir `verify` aşamasını ve `kopru`'nun üç doğrulama olayını görür; `pubspec.lock` ve `cikti/dogrulama.md` `main`'e birleşir), `MigrationTests` (sürüm 3; "yeni sürüm reddedilir" testi 4 ile).
- README'nin aşama tablosuna `verify` satırı eklendi.

## Görev 2 notları
- Ayrıştırıcı: `system`/`permission_denied` → `tool` olayı, metin `Reddedildi: <tool_name>`; `message` alanı (uzun İngilizce açıklama) taşınmaz. `agent_id` yoksa ana ajan; varsa `system`/`task_started` satırındaki `task_id` → `subagent_type` eşlemesiyle alt ajanın adı (örnekte `general-purpose`), eşleme yoksa `alt-ajan`.
- Git: `user.name`/`user.email` her commit ve birleştirmede koşulsuz `-c` ile verilir; `TryGetConfigAsync` ve `IdentityAsync` kalktı, sabitler `FallbackName/FallbackEmail` → `BridgeName/BridgeEmail`.
- API: `retry` önce proje klasörünün temiz olduğunu denetler (klasör yoksa ya da depo değilse denetim atlanır; işçi kendi iletisiyle düşürür) → kirliyse `409` ve yeni iş yok.
- Sözleşmesi değişen testler: `GitCliClientTests.With_machine_identity_commits_as_that_identity` → `With_machine_identity_still_commits_and_merges_as_founder_os` (test deposunda yerel `user.name` tanımlıyken commit ve birleştirme yazarı `Founder OS`); `ProjectEndpointsTests.Retry_on_a_dirty_tree_creates_a_job_that_fails_with_the_dirty_tree_message` → `Retry_on_a_dirty_tree_is_refused_and_creates_no_job` (409, iş yok; klasör temizlenince 201).
- Kırmızı adım bu görevde ayrı gözlenmedi: testler ve kod aynı düzenlemede yazıldı. İlk koşuda iki test kendi hatalarıyla düştü (genel git ayarı testi etkiledi; `checkout -- .` izlenmeyen dosyayı silmedi; aynı saniyedeki commit'lerin sırası) ve düzeltildi. 380 test yeşil.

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
