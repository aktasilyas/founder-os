# K2b Köprü Düzeltmeleri Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** K2 denemesinde çıkan beş eksiği kapatmak: birleştirme kapısından önce testleri köprünün kendisi koşar, reddedilen araç çağrıları akışta görünür, köprünün commit'leri kendi kimliğiyle atılır, kirli ağaçta yeniden deneme önceden reddedilir, deneme projeleri listeden kaldırılabilir.

**Architecture:** Yeni bir `verify` aşaması `develop` ile `review` arasına girer; `merge` gibi ajan çalıştırmaz, köprü proje klasöründe sabit komutları koşar. Diğer dördü mevcut sınıflarda küçük değişikliklerdir.

**Tech Stack:** K2 ile aynı. Yeni paket yok.

**Spec:** `docs/superpowers/ACIK-KONULAR.md` A29-A33. Mevcut sözleşme: `bridge/README.md`, K2 raporu "Görev 5 sonuçları". Kurallar: `bridge/AGENTS.md`.

## Global Constraints

- Kök `AGENTS.md` çalışma protokolü ve `bridge/AGENTS.md` geçerlidir. Rapor: `docs/superpowers/reports/2026-11-25-k2b-kopru-duzeltmeleri-rapor.md`; her görevden sonra güncelle, commit et, push et.
- Bir görev `bridge/` içinde `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test` yeşilken biter. Sözleşmesi değişen mevcut testler güncellenir ve rapora yazılır.
- `mobile/`, `src/`, `bridge/roles/`, `bridge/templates/` değiştirilmez.
- Doğrulama komutları sabittir ve yalnız proje kökünde `pubspec.yaml` varsa koşar: `flutter pub get`, `flutter analyze`, `flutter test`. Her biri en çok 10 dakika. `pubspec.yaml` yoksa aşama "Doğrulama komutu tanımlı değil; testler koşulmadı." uyarısıyla `Done` olur (kapıya gelir, ama uyarı olay olarak görünür).
- Köprünün commit kimliği her zaman `Founder OS <kopru@founder-os.local>`.
- Kullanıcıya dönen metinler Türkçe.

## Review Focus

1. **Kırmızı test kapıya gelmez:** `flutter test` sıfırdan farklı kodla biterse `verify` işi `failed` olur, `review` oluşmaz, proje `phase: failed`; `retry` aynı aşamayı (`verify`) yeniden koşar. Test: Görev 1.
2. **Doğrulama ağacı kirletmez:** komutlar bittiğinde izlenen dosyalarda değişiklik varsa (`pubspec.lock` gibi) köprü bunu `chore: dogrulama` ile dalda commit eder; `main` temiz kalır. Test: Görev 1.
3. **v2 veritabanı:** K2'nin veritabanı v3'e geçer; `stage = 'verify'` ve arşiv sütunu yazılabilir, eski kayıtlar okunur. Test: Görev 1 ve 3.
4. **Arşivlenmiş proje:** listede görünmez, olayları silinmez, kimliği yeniden kullanılamaz; koşan işi varsa arşivlenemez. Test: Görev 3.
5. **Uzun ret iletisi:** `permission_denied` satırındaki uzun İngilizce açıklama akışa taşınmaz; olay kısa ve Türkçedir. Test: Görev 2.

---

### Task 1: `verify` aşaması (A29)

**Files:**
- Create: `Application/ICommandRunner.cs`, `Infrastructure/ProcessCommandRunner.cs`, `Application/Verifier.cs`
- Modify: `Domain/Job.cs` (`Stage.Verify`), `Domain/Pipeline.cs`, `Domain/StageProfile.cs`, `Application/JobWorker.cs`, `Infrastructure/Migrations.cs`, `Infrastructure/Schema.sql`
- Test: `tests/.../Application/VerifierTests.cs`, `Domain/PipelineTests.cs`, `Application/JobWorkerTests.cs`, `Infrastructure/MigrationTests.cs`, `Api/ProjectEndpointsTests.cs`, `Support/FakeCommandRunner.cs`, `Fixtures/bridge-v2.db`

**Interfaces (Produces):**

```csharp
public sealed record CommandResult(int ExitCode, string Output);   // stdout + stderr birleşik, UTF-8
public interface ICommandRunner   // süre dolarsa TimeoutException; çocuk süreç ChildProcessJob'a eklenir
{
    Task<CommandResult> RunAsync(string workDir, string file, IReadOnlyList<string> args, TimeSpan timeout, CancellationToken ct);
}

public sealed record VerifyStep(string Command, int ExitCode, string Tail);   // Tail: çıktının son 40 satırı
public sealed record VerifyReport(bool Ran, bool Passed, IReadOnlyList<VerifyStep> Steps) { public string ToMarkdown(); }
public sealed class Verifier { public Task<VerifyReport> RunAsync(string workDir, CancellationToken ct); }
```

`Pipeline.Next`: `Develop+Done→Verify`, `Verify+Done→Review` (eski `Develop+Done→Review` kalkar). `StageProfiles.Of(Verify)`: ajan `kopru`, rol ve araç yok, çıktı `cikti/dogrulama.md`, kapı yok, süre 30 dakika. İşçi akışı: geliştirme dalına geç → `Verifier.RunAsync` → her komut için bir `tool` olayı ("flutter test: geçti" / "flutter test: başarısız (çıkış 1)") → raporu `cikti/dogrulama.md`'ye yaz → `CommitAllAsync("chore: dogrulama")` → geçtiyse `Done`; kaldıysa `Failed`, hata "Doğrulama başarısız: <ilk başarısız komut>\n<o komutun Tail'i, en çok 1500 karakter>". Bir komut başarısız olursa sonrakiler koşmaz. `flutter` Windows'ta `flutter.bat` olarak çözülür (`ClaudeCliRunner`'daki yol çözümleme örnek alınır). Şema v3 (tek adım, Görev 3'ün sütunu da burada eklenir): `jobs.stage` CHECK'ine `verify`; `projects.archived_at INTEGER NULL`.

- [ ] **Step 1: Başarısız testler.** `Pipeline` tablosu yeni iki geçişle (6 aşama × 8 durum). `Verifier` (sahte komut koşucu): üçü 0 → `Passed`, 3 adım; `analyze` 1 → `Passed == false`, 2 adım, `test` çağrılmadı; `pubspec.yaml` yok → `Ran == false`, komut çağrılmadı; `TimeoutException` → adım çıkış kodu -1, `Passed == false`; 100 satırlık çıktı → `Tail` 40 satır. İşçi: geliştirmeden sonra `verify` oluşur; geçerse `review` kapıya gelir ve `cikti/dogrulama.md` dalda commit'li; kalırsa `Failed`, hata metni "Doğrulama başarısız: flutter test" ile başlar, `review` yok, `retry` yeni `verify` işi açar; `pubspec.yaml` yoksa uyarı olayı ve `Done`. Geçiş: `bridge-v2.db` → `user_version == 3`, eski işler okunur, `stage = 'verify'` ve `projects.archived_at` yazılabilir. API tam zincir testi `verify` aşamasını ve `kopru` ajanının doğrulama olaylarını görür.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): verify stage runs analyze and tests before review`, rapor, push.

### Task 2: Ret olayları, commit kimliği, kirli ağaçta yeniden deneme (A30, A31, A32)

**Files:**
- Modify: `Application/StreamJsonParser.cs`, `Infrastructure/GitCliClient.cs`, `Api/JobEndpoints.cs`, `Api/Contracts.cs`
- Test: `tests/.../Application/StreamJsonParserTests.cs`, `Infrastructure/GitCliClientTests.cs`, `Api/ProjectEndpointsTests.cs`

- [ ] **Step 1: Başarısız testler.** Ayrıştırıcı: `hata.jsonl` içindeki `system`/`permission_denied` satırı → bir `Tool` olayı, metni tam olarak `Reddedildi: Write`; `alt-ajan.jsonl` içindeki ret → `Reddedildi: PowerShell`, ajanı alt ajanın adı (`agent_id` eşlemesi yoksa `alt-ajan`); olay metninde "Permission to use" geçmez. Git: makinede başka bir `user.name` tanımlıyken (`git config` ile test deposunda) `CommitAllAsync` ve `MergeNoFfAsync` commit'lerinin yazarı `Founder OS <kopru@founder-os.local>`. API: kirli ağaçta `POST /api/jobs/{id}/retry` → `409 "Proje klasöründe commit edilmemiş değişiklik var. Önce klasörü temizle ya da commit et."`, yeni iş oluşmaz.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. Git kimliği koşulsuz `-c user.name=… -c user.email=…` olur; `TryGetConfigAsync` kullanımı kalkar.
- [ ] **Step 4:** Yeşil. K2'nin "kirli ağaçta `retry` 201" testi bu davranışa güncellenir.
- [ ] **Step 5:** Commit `fix(bridge): denial events, bridge commit identity, retry guard`, rapor, push.

### Task 3: Projeyi arşivleme (A33)

**Files:**
- Modify: `Domain/Project.cs`, `Application/IJobStore.cs`, `Infrastructure/SqliteJobStore.cs`, `Infrastructure/Migrations.cs`, `Infrastructure/Schema.sql`, `Api/ProjectEndpoints.cs`, `Api/Contracts.cs`, `bridge/README.md`
- Test: `tests/.../Infrastructure/SqliteJobStoreTests.cs`, `Infrastructure/MigrationTests.cs`, `Api/ProjectEndpointsTests.cs`

**Interfaces (Produces):**

```csharp
public sealed record Project(string Id, string Name, string Idea, DateTimeOffset CreatedAt, DateTimeOffset? ArchivedAt);
// Projenin koşan ya da sıradaki işi varsa false döner ve hiçbir şey yazmaz.
Task<bool> ArchiveProjectAsync(string id, CancellationToken ct);
```

| Uç | Yanıt |
|---|---|
| `DELETE /api/projects/{id}` | `204`; proje yoksa `404 "Proje bulunamadı."`; zaten arşivliyse `204`; koşan ya da sıradaki işi varsa `409 "Projenin süren işi var; önce iptal et."` |
| `GET /api/projects` | arşivliler listede yok; `?archived=true` ile yalnız arşivliler |
| `GET /api/projects/{id}` | arşivli proje de okunur; yanıtta `archivedAt` |
| `POST /api/projects` | arşivli kimlikle → `409 "Bu kimlikle bir proje zaten var."` |

`projects.archived_at` sütunu Görev 1'in v3 geçişinde eklendi; bu görev yeni geçiş yazmaz. Arşivleme yalnız bu sütunu yazar; işler, olaylar ve proje klasörü olduğu gibi kalır (klasörü İlyas elle siler).

- [ ] **Step 1: Başarısız testler:** yukarıdaki tablonun her satırı; arşivlenen projenin olay akışı hâlâ okunur.
- [ ] **Step 2:** Kırmızı.
- [ ] **Step 3:** Yaz. README'ye uç ve "deneme projelerini kaldırma" notu.
- [ ] **Step 4:** Yeşil.
- [ ] **Step 5:** Commit `feat(bridge): archive projects`, rapor, push.

### Task 4: Gerçek koşu

- [ ] **Step 1:** Köprüyü başlat (veritabanı v3'e geçer; günlükte hata yok). `DELETE` ile `deneme` ve `k2-surec-deneme` projelerini arşivle; listede yalnız `not-defteri` kaldığını gör.
- [ ] **Step 2:** `id: "sayac"`, `name: "Sayaç"`, fikir "Tek düğmeli sayaç: düğmeye basınca sayı artar, sıfırla düğmesi var." projesini aç; `kapsam` kapısını "K2b kabul denemesi" notuyla onayla. Akışta `verify` aşamasını ve üç doğrulama olayını gör; `cikti/dogrulama.md` oluştu mu, `review` ondan sonra mı başladı.
- [ ] **Step 3:** `birlestirme` kapısında **onaylama**; reddet (not: "K2b kabul denemesi, birleştirme sınanmadı"). `phase: stopped`. Proje klasöründe `git log --format="%an %s"` → köprü commit'lerinin yazarı `Founder OS`.
- [ ] **Step 4:** Rapora yaz: `verify` süresi, doğrulama raporunun içeriği, akışta "Reddedildi:" olayı çıktıysa metni, yeni rol dosyalarıyla (mimar 25 Kasım'da düzeltti) araştırma ve kapsam belgelerinin ilk satırı (giriş cümlesi kaldı mı), kabul ölçütlerinde `flutter`/`dart` dışı komut var mı.
- [ ] **Step 5:** Raporu "bitti — İlyas'ın kabulünü bekliyor" yap, commit `docs(bridge): K2b run`, push.
