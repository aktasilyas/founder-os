# K1 köprü çekirdeği — rapor

Plan: `docs/superpowers/plans/2026-11-25-k1-kopru-cekirdegi.md`

## Durum

**Takıldı** — Görev 1 Step 2: `claude -p` abonelikle çalışmadı (OAuth oturumu düşmüş). Plandaki dur kuralı gereği durdum.

## Kaldığı yer

- Son biten: Görev 1 Step 1 (sürümler) ve Step 2 denemesi (başarısız); bulgular `bridge/spike/README.md`, örnek `bridge/spike/samples/giris-yok.jsonl`. Commit: `chore(bridge): spike blocked on expired claude login`.
- Sıradaki: Görev 1 Step 2'yi İlyas yeniden giriş yaptıktan sonra tekrar koşmak; ardından Step 3–8.
- Yarım kalan: Görev 1 Step 3–7 (araçlı koşu, alt ajan, izin reddi, .NET `Process` ile canlı akış, örneklerin gizlenmesi). Ürün kodu yazılmadı.

## Plandan sapmalar

- Deneme koşusu ortamdan yalnız `ANTHROPIC_API_KEY`/`ANTHROPIC_AUTH_TOKEN` değil, bütün `ANTHROPIC_*` ve `CLAUDE*` değişkenleri çıkarılarak yapıldı. Neden: ajan masaüstü uygulamasının içinde çalışıyor; bu oturumun ortamı `ANTHROPIC_BASE_URL`, `CLAUDE_CODE_*` gibi ana oturuma ait değişkenler taşıyor. Köprünün kendi başına başlatacağı süreci temsil etmek için temiz ortam gerekiyordu.
- Örnek dosya adı `giris-yok.jsonl` (planda yok); `basit.jsonl` başarılı koşu için ayrıldı.

## Sorunlar

Açık:
- `claude -p` çıkış kodu 1, sonuç satırı: `"is_error":true,"result":"Failed to authenticate: OAuth session expired and could not be refreshed"`. `claude auth status` → `"loggedIn": false, "authMethod": "none"`. `~/.claude/.credentials.json` içindeki `claudeAiOauth.expiresAt` = 0 (`subscriptionType: max`).

- 2. deneme (İlyas "giriş yaptım" dedikten sonra, 14:36): sonuç aynı. `claude auth status` yine `loggedIn: false`; `~/.claude/.credentials.json` son değişiklik 14:33, `claudeAiOauth` içinde erişim ve yenileme belirteci yok, `expiresAt: 0`. Giriş bu dosyaya yazılmamış görünüyor (başka bir yapılandırma klasörüne ya da masaüstü uygulamasına girilmiş olabilir). Masaüstü uygulaması bu dosyayı yeniden yazıyor olabilir; doğrulanmadı.

## Ertelenen bulgular

- Çocuk koşuya kullanıcının global eklentileri, hook'ları ve MCP sunucuları giriyor (init'te 61 araç, 15 MCP sunucusu, `SessionStart` hook çıktısı). `--allowedTools` kullanımı sınırlar ama eklenti metinleri sistem istemine karışıyor. Görev 5'te `--strict-mcp-config`, `--setting-sources` gibi bayraklarla yalıtım düşünülebilir; sabit komut satırı plan kuralı olduğu için mimara soruldu.
- Hata `is_error: true` ile gelirken `subtype` yine `"success"`; ayrıştırıcı `is_error`'a bakmalı.
- `.NET` 10 SDK yok; `net8.0` hedeflenecek (SDK 9.0.308, çalışma zamanı 8.0.22 yüklü).
- `claude` npm `.cmd` sarmalayıcısı; `Process` ile başlatma biçimi Görev 1 Step 6'da doğrulanacak.

## İlyas'tan beklenen

1. Bir terminalde `claude` çalıştırıp `/login` ile Max hesabına yeniden giriş yapmak.
2. Ardından `claude auth status` çıktısında `"loggedIn": true` görmek.
3. Bu planı uygulayan ajanı yeniden başlatmak (Görev 1 Step 2'den devam).

## Mimara sorular

1. Çocuk koşuya kullanıcının global eklenti/hook/MCP ayarları sızıyor. Sabit komuta `--strict-mcp-config` ve `--setting-sources project` (ya da eşdeğeri) eklenebilir mi? Aksi hâlde araştırmacının sistem istemine ilgisiz eklenti metinleri giriyor.
