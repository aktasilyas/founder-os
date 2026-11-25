# K1 deneme (Görev 1) — bulgular

Durum: **takıldı** (25 Kasım 2026). Step 2 abonelikle çalışmadı; plandaki dur kuralı gereği Step 3–7 yapılmadı.

## Araç sürümleri (Step 1)

| Araç | Çıktı |
|---|---|
| `claude --version` | `2.1.318 (Claude Code)` |
| `dotnet --version` | `9.0.308` (yüklü tek SDK) |
| Çalışma zamanları | `Microsoft.NETCore.App` ve `Microsoft.AspNetCore.App` 8.0.22 ve 9.0.11 |
| `where claude` | `%APPDATA%\npm\claude` (sh betiği) ve `%APPDATA%\npm\claude.cmd` |

`claude` npm ile kurulmuş; Windows'ta `.cmd` sarmalayıcısı üzerinden başlar. .NET'ten `Process` ile başlatırken `FileName = "claude.cmd"` (ya da `cmd.exe /c`) gerekecek; doğrudan `claude` adı `CreateProcess` ile bulunmaz. Görev 5'te netleştirilecek.

`net10.0` SDK'sı yok; LTS olarak `net8.0` hedeflenecek (SDK 9 ile derlenir, 8.0 çalışma zamanı yüklü).

## Step 2 — basit koşu: başarısız

Komut (boş geçici klasörde, ortamdan bütün `ANTHROPIC_*` ve `CLAUDE*` değişkenleri çıkarılarak; istem stdin'den UTF-8):

```
claude -p --output-format stream-json --verbose --permission-mode dontAsk --allowedTools Read --append-system-prompt-file <roller>.md
```

Sonuç: çıkış kodu **1**, ~4,7 saniye, 5 satır. Son satır:

```
{"type":"result","subtype":"success","is_error":true,"result":"Failed to authenticate: OAuth session expired and could not be refreshed", ...}
```

`claude auth status` (aynı temiz ortamda): `"loggedIn": false, "authMethod": "none"`. `~/.claude/.credentials.json` içinde `claudeAiOauth` var (`subscriptionType: max`) ama `expiresAt: 0`; yenileme başarısız. Yani bu makinedeki tek başına CLI'nin abonelik girişi düşmüş. Masaüstü uygulamasının içindeki oturum kendi girişini taşıyor (ortam değişkenleriyle), köprünün başlatacağı süreç bunu kullanamaz ve kullanmamalı.

Örnek: `samples/giris-yok.jsonl` (kişisel yollar `<gizlendi>`, uzun alanlar kısaltıldı). Görev 3 ve Görev 5 için "giriş yapılmamış" yolunun gerçek örneği olarak işe yarar.

## Yan bulgular (giriş yokken de görülenler)

- `init` satırı `apiKeySource: "none"`, `permissionMode: "dontAsk"`, `model`, `session_id` alanlarını taşıyor. `session_id` init'ten önce gelen `hook_started`/`hook_response` satırlarında da var.
- **Kullanıcının global eklentileri ve hook'ları çocuk koşuya giriyor:** init'ten önce iki `system` satırı (`hook_started`, `hook_response`, `SessionStart:startup`) geliyor; `tools` listesinde 61 araç, 15 MCP sunucusu, 11 eklenti görünüyor. `--allowedTools` kullanımı kısıtlar ama sistem istemine eklenti metinleri (örneğin superpowers SessionStart çıktısı) karışıyor. Ayrıştırıcı bilinmeyen `system` alt türlerini atlamalı.
- Giriş hatası `is_error: true` ile geliyor ama `subtype` yine `"success"`; hata tespiti `subtype`'a değil `is_error`'a bakmalı.
- Hata durumunda bir `assistant` satırı da geliyor (`model: "<synthetic>"`, metin = hata iletisi).

## Yapılmayanlar

Step 3 (araçlı koşu), Step 4 (alt ajan), Step 5 (izin reddi), Step 6 (.NET `Process` ile canlı akış) ve Step 7'nin soruları giriş düzelene kadar bekliyor. `Runner/` yazılmadı.

## Yeniden denemek için

İlyas bir terminalde `claude` çalıştırıp `/login` ile Max hesabına yeniden girer; ardından `claude auth status` → `"loggedIn": true` görülür. Sonra Görev 1 Step 2'den devam edilir.
