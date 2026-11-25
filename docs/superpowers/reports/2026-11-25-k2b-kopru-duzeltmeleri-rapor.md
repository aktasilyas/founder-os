# K2b köprü düzeltmeleri — rapor

## Durum
Bitti. İlyas'ın kabulü bekleniyor.

## Kaldığı yer
- Son biten görev: Görev 4 (gerçek koşu), commit `docs(bridge): K2b run`. Görev 1: `a202722`, Görev 2: `3c82344`, Görev 3: `fcf07e2`, Görev 4'te bulunan hatanın düzeltmesi: `a40356e`.
- Sıradaki görev: yok. Plandaki bütün görevler bitti.
- Yarım kalan iş: yok. Köprü kapatıldı (koşudan önce de çalışmıyordu).

## Görev 1 notları
- Kırmızı adım: yeni geçişler ve testler yazıldıktan sonra 9 test düştü (geçiş tablosu, zincir, geçiş sürümü, tam zincir); kod yazıldıktan sonra 377 test yeşil.
- `Verifier` komutları `ICommandRunner` ile koşar; gerçeklemesi `ProcessCommandRunner` (kabuksuz, stdout+stderr birleşik, `ChildProcessJob`'a eklenir, ad PATH'te `.exe` → `.bat` → `.cmd` sırasıyla çözülür; `flutter` Windows'ta `flutter.bat`). Çocuk sürecin ortamı `ClaudeCliRunner.SanitizeEnvironment` ile temizlenir.
- İşçi akışı: geliştirme dalına geç → komutlar → her komut için `tool` olayı (`flutter test: geçti` / `flutter test: başarısız (çıkış 1)`) → `cikti/dogrulama.md` → `chore: dogrulama` (dalda). Dalda kalınır (Görev 4'te düzeltildi, bkz. "Sorunlar"). Geçerse `Done` (sonuç = rapor), kalırsa `Failed` ("Doğrulama başarısız: <komut>\n<son 40 satır, en çok 1500 karakter>"). `pubspec.yaml` yoksa `message` olayı "Doğrulama komutu tanımlı değil; testler koşulmadı." ve `Done`.
- Şema v3: `jobs.stage` CHECK'ine `verify` (tablo yeniden kurulur, rowid korunur), `projects.archived_at INTEGER NULL`. v1 → v2 → v3 tek transaction'da sırayla. Fixture: `Fixtures/bridge-v2.db` (K2 `Schema.sql` + `bridge-v2-data.sql`, Python `sqlite3` ile üretildi).
- Sözleşmesi değişen mevcut testler: `PipelineTests` (6 aşama, 48 çift), `PipelineServiceTests` (Develop+Done→Verify, Verify+Done→Review), `JobWorkerTests` (tam zincir commit listesine `chore: dogrulama`, aşama listelerine `Verify`), `ProjectEndpointsTests` (tam zincir `verify` aşamasını ve `kopru`'nun üç doğrulama olayını görür; `pubspec.lock` ve `cikti/dogrulama.md` `main`'e birleşir), `MigrationTests` (sürüm 3; "yeni sürüm reddedilir" testi 4 ile).
- README'nin aşama tablosuna `verify` satırı eklendi.

## Görev 2 notları
- Ayrıştırıcı: `system`/`permission_denied` → `tool` olayı, metin `Reddedildi: <tool_name>`; `message` alanı (uzun İngilizce açıklama) taşınmaz. `agent_id` yoksa ana ajan; varsa `system`/`task_started` satırındaki `task_id` → `subagent_type` eşlemesiyle alt ajanın adı (örnekte `general-purpose`), eşleme yoksa `alt-ajan`.
- Git: `user.name`/`user.email` her commit ve birleştirmede koşulsuz `-c` ile verilir; `TryGetConfigAsync` ve `IdentityAsync` kalktı, sabitler `FallbackName/FallbackEmail` → `BridgeName/BridgeEmail`.
- API: `retry` önce proje klasörünün temiz olduğunu denetler (klasör yoksa ya da depo değilse denetim atlanır; işçi kendi iletisiyle düşürür) → kirliyse `409` ve yeni iş yok.
- Sözleşmesi değişen testler: `GitCliClientTests.With_machine_identity_commits_as_that_identity` → `With_machine_identity_still_commits_and_merges_as_founder_os` (test deposunda yerel `user.name` tanımlıyken commit ve birleştirme yazarı `Founder OS`); `ProjectEndpointsTests.Retry_on_a_dirty_tree_creates_a_job_that_fails_with_the_dirty_tree_message` → `Retry_on_a_dirty_tree_is_refused_and_creates_no_job` (409, iş yok; klasör temizlenince 201).
- Kırmızı adım bu görevde ayrı gözlenmedi: testler ve kod aynı düzenlemede yazıldı. İlk koşuda iki test kendi hatalarıyla düştü (genel git ayarı testi etkiledi; `checkout -- .` izlenmeyen dosyayı silmedi; aynı saniyedeki commit'lerin sırası) ve düzeltildi. 380 test yeşil.

## Görev 3 notları
- `Project` kaydına `ArchivedAt` (isteğe bağlı, varsayılan null). `IJobStore`: `ArchiveProjectAsync`, `ListArchivedProjectsAsync`; `ListProjectsAsync` artık yalnız arşivlenmemişleri döner (açılış kurtarması da arşivlileri ilerletmez).
- Arşivleme tek `UPDATE` ifadesidir: `archived_at = COALESCE(archived_at, now)`, koşul "proje var ve `queued`/`running` işi yok". Denetim ile yazma arasına iş giremez; ikinci arşivleme zamanı değiştirmez.
- API: `DELETE /api/projects/{id}` (204 / 404 / 409), `GET /api/projects?archived=true`, yanıtlarda `archivedAt`. Arşivli kimlikle `POST` zaten var olan "Bu kimlikle bir proje zaten var." `409`'unu döner.
- README: uç tablosu ve "Deneme projelerini kaldırma" bölümü.
- Kırmızı adım: yeni testler önce derleme hatasıyla düştü (arayüz ve yöntemler yoktu); ardından kod yazıldı, 387 test yeşil.

## Görev 4 sonuçları (gerçek koşu, 25 Kasım)
- Köprü açıldı, `user_version` 2 → 3 geçti, günlükte hata yok. `deneme` ve `k2-surec-deneme` `DELETE` ile arşivlendi (204); listede yalnız `not-defteri` kaldı, `?archived=true` ikisini gösterdi.
- `sayac` projesi açıldı. Araştırma 1 dk 36 sn, kapsam 25 sn sürdü.
- **Kapı onayı:** Bu deneme koşusunda `kapsam` kapısını ben (uygulayan ajan) plan gereği "K2b kabul denemesi" notuyla onayladım. Şefin önerisi "no-go" idi (pazar kalabalık, ayrışma yok); onay yalnız köprüyü sınamak içindir, ürün kararı değildir.
- Geliştirme 1 dk 45 sn sürdü. Doğrulama yaklaşık 11 sn sürdü (`15:47:00` → `15:47:11`, UTC). Akışta `kopru` ajanından üç `tool` olayı geldi: `flutter pub get: geçti`, `flutter analyze: geçti`, `flutter test: geçti`. `cikti/dogrulama.md` dalda `chore: dogrulama` ile commit'lendi. İçeriği: "Sonuç: geçti.", `flutter analyze` "No issues found!", `flutter test` 5 test ("All tests passed!"): iki `pubspec` testi ve üç widget testi (0→1, 50 basış, 3→Sıfırla→0). İnceleme doğrulamadan sonra açıldı.
- **İlk denemede inceleme düştü:** "Proje klasöründe commit edilmemiş değişiklik var; aşama başlatılmadı." Ayrıntısı "Sorunlar"da. Düzeltme `a40356e` ile geldi. Köprü yeniden başlatıldı, düşen inceleme `retry` ile yeniden koşuldu (201) ve 36 sn sonra `birlestirme` kapısına geldi. İncelemenin hükmü "birleştirilebilir" idi.
- `birlestirme` kapısı **onaylanmadı**; "K2b kabul denemesi, birleştirme sınanmadı" notuyla reddedildi. Proje `phase: stopped`.
- `git log --all --format="%an %s"`: yedi commit'in hepsinin yazarı `Founder OS`. Commit'ler: `chore: project skeleton`, `docs: arastirma`, `docs: kapsam`, `feat: ilk özellik`, `docs: degisiklik`, `chore: dogrulama`, `docs: inceleme`.
- "Reddedildi:" olayı: bu koşuda çıkmadı (hiçbir ajan izni olmayan bir araç çağırmadı).
- Yeni rol dosyaları: `cikti/arastirma.md` doğrudan `## Özet` ile, `cikti/kapsam.md` doğrudan `## Öneri` ile başlıyor; giriş cümlesi yok. İnceleme `## Hüküm` ile başlıyor.
- Kabul ölçütlerinde yalnız `flutter analyze` ve `flutter test` geçiyor; `flutter`/`dart` dışı komut yok.

## Plandan sapmalar
- Arşivlenmiş projede `CreateNextAsync` iş açmaz (planda yoktu). Neden: kapıda bekleyen ya da düşmüş bir iş arşivlendikten sonra onay/`retry` ile yeniden koşmasın; arşivli projenin `retry`'ı `409 "Bu iş yeniden denenemez."` döner, onay kaydedilir ama zincir ilerlemez.
- Açılış kurtarması: köprü doğrulamanın ortasında ölürse, komutların bıraktığı değişiklikler dalda `chore: dogrulama` ile commit edilir ve dalda kalınır (planda yoktu; aksi hâlde `pubspec.lock` gibi değişiklikler ağacı kirli bırakıp `retry`'ı düşürürdü).
- Görev 4'te bulunan hata, plan dışı bir commit'le (`a40356e`, `fix(bridge): verify stays on the develop branch`) düzeltildi. Kod artık planın ilk tarifine uyuyor: doğrulama geliştirme dalında kalır.
- `ProjectScaffolderTests.Repository_is_on_main_with_one_clean_skeleton_commit_and_no_remote` K2b'den önce de kırmızıydı: mimar `a330705`'te `templates/proje/.gitattributes` ekledi, test güncellenmemişti. Beklenen dosya listesine `.gitattributes` eklendi.

## Sorunlar
- Çözüldü (Görev 4): Görev 1'de doğrulama bitince `main`'e dönmeyi kendim eklemiştim. Gerçek koşuda geliştirici `android/.gitignore` ve `ios/.gitignore` dosyalarını yalnız dalda ekledi. `flutter pub get`, bu dosyaların yok saydığı 15 üretilmiş dosya oluşturdu (`android/local.properties`, `android/gradlew`, `ios/Flutter/Generated.xcconfig` gibi). `main`'e dönülünce bu dosyalar izlenmeyen dosya oldu ve inceleme hata verdi: "Proje klasöründe commit edilmemiş değişiklik var; aşama başlatılmadı." Düzeltme: doğrulama dalda kalır (`a40356e`). Gerçek git ile sınayan test eklendi: `Files_ignored_only_on_the_branch_do_not_block_review`. Bu test düzeltmeden önce kırmızıydı, sonra 388 test yeşil. `sayac` klasörünü elle bir kez dala geçirdim (`git switch ozellik/528da47b`), çünkü eski köprü onu `main`'de bırakmıştı.
- Çözüldü: Git Bash heredoc'larında `\b`, `\n` kaçışları bozuldu; düzenleme betikleri dosyaya yazılıp çalıştırıldı.
- Çözüldü: Köprü çalışırken `dotnet build` hata verdi (`FounderOs.Bridge.exe` kilitliydi). Köprü durdurulup derlendi.

## Ertelenen bulgular
- Aynı sorun K2'den beri `develop` koşusu düşünce ya da iptal edilince de var. `SaveWipAsync` `main`'e döner. Geliştirici dalda `.gitignore` eklediyse ve üretilmiş dosyalar varsa, `main`'de izlenmeyen dosyalar kalır ve `retry` 409 döner. Gerçek koşuda görülmedi. Önerim: `SaveWipAsync` de dalda kalsın; `develop`'un `retry`'ı yeni dalı zaten `main`'den açıyor.
- `ProcessCommandRunner` gerçek `flutter.bat` ile yalnız gerçek koşuda sınandı. Birim testleri `git` ve `ping` kullanıyor.

## İlyas'tan beklenen
- K2b'nin kabulü. `sayac` deneme projesi `stopped` durumunda ve dalda duruyor. İstersen `DELETE /api/projects/sayac` ile arşivle, klasörü `C:\FounderOS\projeler\sayac` elle sil.

## Mimara sorular
- `develop` düşünce ya da iptal edilince `main`'e dönme davranışı ("Ertelenen bulgular"daki ilk madde) değişsin mi?
