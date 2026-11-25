# K1 deneme (Görev 1) — bulgular

Durum: **bitti** (25 Kasım 2026). İlk deneme abonelik girişi düşmüş olduğu için takıldı; İlyas `claude auth login` ile yeniden girdikten sonra bütün adımlar koştu.

## Araç sürümleri (Step 1)

| Araç | Çıktı |
|---|---|
| `claude --version` | `2.1.332 (Claude Code)` (ilk denemede 2.1.318; giriş sırasında güncellendi) |
| `dotnet --version` | `9.0.308` (yüklü tek SDK) |
| Çalışma zamanları | `Microsoft.NETCore.App` ve `Microsoft.AspNetCore.App` 8.0.22 ve 9.0.11 |
| `where claude` | `%APPDATA%\npm\claude` (sh betiği), `%APPDATA%\npm\claude.cmd` |

`claude.cmd` yalnızca yerel bir ikiliyi çağıran npm sarmalayıcısı: `%APPDATA%\npm\node_modules\@anthropic-ai\claude-code\bin\claude.exe %*`. .NET'ten iki biçim de çalıştı (Step 6). Köprü için öneri: `Bridge__ClaudePath` doğrudan `claude.exe` olsun (ya da `claude.cmd` verilirse yanındaki `node_modules\...\claude.exe` çözülsün); böylece `cmd.exe` tırnaklama kuralları devreye girmez ve `Kill(entireProcessTree)` doğrudan asıl süreci öldürür.

`net10.0` SDK'sı yok; köprü `net8.0` hedefler (SDK 9 ile derlenir, 8.0 çalışma zamanı yüklü).

## Komut ve ortam

```
claude -p --output-format stream-json --verbose --permission-mode dontAsk --allowedTools <liste> --append-system-prompt-file <dosya>
```

İstem stdin'den BOM'suz UTF-8, ardından stdin kapatıldı. Deneme koşuları ortamdan bütün `ANTHROPIC_*` ve `CLAUDE*` değişkenleri çıkarılarak yapıldı (masaüstü uygulamasının içinden çalışıldığı için; ayrıntı raporda).

## Örnekler

| Dosya | İstem | Araçlar | Sonuç |
|---|---|---|---|
| `samples/basit.jsonl` | "İki cümleyle Ankara'yı anlat." (rol dosyaları) | `Read` | çıkış 0, `is_error: false`, ~9 sn, 11 satır |
| `samples/arac.jsonl` | "Flutter'ın güncel kararlı sürümünü bul ve kaynağıyla yaz." (rol dosyaları) | araştırma listesi | çıkış 0, ~73 sn, 37 satır; `ToolSearch`, `WebSearch`, `Agent`(web-fetch) + 3 `WebFetch` |
| `samples/alt-ajan.jsonl` | "Agent aracıyla bir alt ajan başlat; … dosyaları saymak" (nötr sistem istemi) | araştırma listesi | çıkış 0, alt ajan `general-purpose`, 2 izin reddi (Bash, PowerShell) |
| `samples/hata.jsonl` | "Write aracıyla … not.txt yaz" (nötr sistem istemi) | araştırma listesi | çıkış 0, `Write` reddedildi |
| `samples/giris-yok.jsonl` | basit istem, giriş düşükken | `Read` | çıkış 1, `is_error: true`, "Failed to authenticate: OAuth session expired…" |

Rol dosyalarıyla koşulan ilk alt-ajan ve hata denemelerinde araştırmacı rolü isteği kendisi reddetti (alt ajan başlatmadı, dosya yazmayı denemedi); bu yüzden o iki örnek nötr bir sistem istemiyle yeniden alındı. Kişisel yollar ve kullanıcı adı `<gizlendi>`, uzun init listeleri ve hook çıktısı `<kisaltildi>`. Dosyalar `.gitattributes` ile `-text` işaretli (satır sonu LF kalır).

## Satır biçimi (ayrıştırıcı için)

- Sıra: `system/hook_started`, `system/hook_response` (kullanıcının global SessionStart hook'u), `system/init`, ardından `system/commands_changed`, `system/thinking_tokens`, `assistant`, `user`, `rate_limit_event`, `system/task_*`, `system/permission_denied`, en sonda `result`.
- Her satırda `session_id` var; `init` dahil.
- `assistant.message.content[]` blok türleri: `thinking` (metni boş `""`), `text`, `tool_use` (`name`, `id`, `input`).
- `user` satırları araç sonuçları (`tool_result`, hata ise `is_error: true`) ve alt ajanın aldığı istem.
- `result`: `is_error`, `subtype` (giriş hatasında bile `"success"`!), `result` (tam metin), `num_turns`, `duration_ms`, `total_cost_usd`, `permission_denials[]`. `result` satırının ilk anahtarı `type` değil; ayrıştırıcı anahtar sırasına güvenmemeli.
- Bilinmeyen/ek türler: `rate_limit_event`, `tool_progress`, `system/commands_changed`, `system/thinking_tokens`, `system/task_started|task_progress|task_updated|task_notification` → olay üretmemeli.

### Alt ajan

- Şefin `tool_use` bloğu `name: "Agent"`, `input.subagent_type` (ör. `web-fetch`, `general-purpose`), `input.description`.
- Alt ajanın her `assistant`/`user` satırında `parent_tool_use_id` = o `tool_use.id`. **Ayrıca alt ajanın `assistant` satırlarında doğrudan `subagent_type`, `agent_id` ve `task_description` alanları var**; yani ad için eşleme tutmaya gerek yok, `subagent_type` okunur, yoksa eşlemeye, o da yoksa `alt-ajan`'a düşülür.
- `system/task_started` satırı da `tool_use_id`, `subagent_type`, `description` taşıyor.
- Alt ajanın sonucu şefe `parent_tool_use_id` boş bir `user/tool_result` olarak döner.

### İzin reddi

`dontAsk` kipinde izinli olmayan araç çağrısı üç yerde görünür: `system/permission_denied` satırı, aynı araç için `is_error: true` taşıyan `tool_result` ("Permission to use Write has been denied because Claude Code is running in don't ask mode…"), sonuçta `permission_denials[]` (araç adı ve girdisiyle). Koşu yine çıkış 0 ve `is_error: false` ile biter.

## Step 6 — .NET `Process` ile canlı akış

`Runner/` (`net8.0`, atılabilir): `ProcessStartInfo` + `ArgumentList`, `RedirectStandardInput/Output/Error`, `StandardOutputEncoding`/`StandardInputEncoding` = BOM'suz UTF-8, stdin'e istem yazılıp kapatıldı, stdout `ReadLineAsync` ile okundu.

- `claude.exe` doğrudan: satırlar 671 ms (hook), 3020 ms (init), 4886 ms ve 6447 ms (assistant), 6490 ms (result) anlarında geldi; **akış canlı**. Çıkış 0, stderr boş.
- `claude.cmd`: aynı şekilde çalıştı (çıkış 0, ~12,8 sn).
- Dosyaya yazılan satırlar geçerli UTF-8 JSON; "Türkiye", "başkent" gibi kelimeler bozulmadan.

## Sorular

| Soru | Yanıt |
|---|---|
| Abonelikle çalıştı mı? | Evet. `claude auth status` → `loggedIn: true, authMethod: "claude.ai", subscriptionType: "max"`. `init` satırında `apiKeySource: "none"` (API anahtarı kullanılmıyor); model `claude-opus-5-5`. `rate_limit_event` satırları abonelik sınır bilgisini taşıyor. |
| Akış canlı mı? | Evet (Step 6 zamanları). |
| Alt ajan ayrılabiliyor mu? | Evet: `parent_tool_use_id` ve alt ajan satırındaki `subagent_type`. |
| `--append-system-prompt-file` kabul edildi mi? | Evet; rol kuralları uygulandı (araştırmacı dosya yazmayı ve alt ajanı reddetti, Türkçe ve kurallara uygun yanıt verdi). |
| Sürüm farkları | `result.subtype` hata durumunda da `"success"`; `thinking` blokları boş metinle geliyor; init'ten önce hook satırları var; `Agent` ve `ToolSearch` `--allowedTools` listesinde olmadan kullanılabiliyor (aşağıda). |

## Dikkat: liste dışı araçlar ve kullanıcı ayarları

- `arac.jsonl` koşusunda model `--allowedTools` listesinde olmayan `ToolSearch` ve `Agent` araçlarını izin reddi olmadan kullandı; alt ajan (web-fetch) kendi içinde `WebFetch` çağırdı. `alt-ajan.jsonl`'de `general-purpose` alt ajan `Bash` ve `PowerShell` denedi; bunlar reddedildi. Yani alt ajan da aynı izin listesine tabi, ama `Agent`'ın kendisi engellenmiyor.
- Kullanıcının global eklentileri, hook'ları ve MCP sunucuları çocuk koşuya giriyor (init'te onlarca araç, `SessionStart` hook çıktısı sistem istemine ekleniyor).
- İkisi de raporda mimara soruldu; Görev 5 plandaki sabit komutla yazılır.
