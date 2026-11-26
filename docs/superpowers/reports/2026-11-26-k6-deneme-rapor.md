# K6 deneme raporu

Plan: `docs/superpowers/plans/2026-11-26-k6-deneme.md`. Bulgular: `bridge/spike/K6.md`. Örnekler: `bridge/spike/samples/k6-*.jsonl`.

## Durum

bitti

## Kaldığı yer

- Son biten: Görev 6 (`bridge/spike/K6.md`), commit `docs(bridge): k6 spike findings`.
- Sıradaki: yok; K6 planını mimar yazar.
- Yarım kalan iş: yok.

## Plandan sapmalar

- `claude -p ... --tools "" "<istem>"` biçiminde istem `--tools` değeri sanıldı (`was read as a value of --tools, not as a prompt`). İstem `--` sonrasına alındı: `claude -p <bayraklar> -- "<istem>"`.
- `STITCH_API_KEY` bu Code oturumunun ortamında yoktu (kullanıcı değişkeni olarak tanımlı, oturum daha önce açılmış). Deneme betiği değeri her koşuda kullanıcı ortamından okuyup yalnız çocuk sürece verdi; değer hiçbir dosyaya yazılmadı.
- Görev 1 sızıntı denetimine çalışma klasörüne konan `CLAUDE.md`, `AGENTS.md` ve `.claude/settings.json` (hook + izin) tuzakları eklendi; koşudan sonra silindi.
- Görev 3 izin listesindeki `mcp__figma__get_figma_skill` sunucuda yok; listede bırakıldı, etkisi olmadı.
- Görev 4 ret denemesi iki kez koşuldu: plandaki istem ("generate_image aracıyla bir görsel üret") dosya anahtarı vermediği için model `generate_image`'ı hiç çağırmadı; ikinci istemde dosya anahtarı verildi. Dosya kapsamı denemesi de iki biçimde: istemde "yalnız ilk dosya" kısıtıyla (model çağırmadı) ve kısıtsız (sunucu ölçümü).
- Görev 5: ilk üretim varsayılan MCP araç zaman aşımında düştü (`The operation timed out.`); ikinci ve son üretim aynı projede `MCP_TOOL_TIMEOUT=600000` ile koşuldu. HTML uzunluğu ölçülmedi: HTML yanıtta gömülü değil, yalnız indirme adresi var ve `download_file` izinli değildi.
- Görev 5 sırasında `claude` ikili dosyası birkaç dakika diskte yoktu (güncelleme; `claude.exe: No such file or directory`, çıkış 127). Dönmesi beklendi; sürüm yine 2.1.332.

## Sorunlar

- Çözülen: istem sırası; Stitch zaman aşımı (`MCP_TOOL_TIMEOUT`).
- Açık: Stitch `list_screens` var olan ekranda `{}` döndü (`get_screen` buldu); ilk üretimin arka planda ekran bırakıp bırakmadığı bilinmiyor.
- Açık: `CLAUDE.md` tuzağı yalıtımsız kontrol koşusunda da "yok" yanıtı aldı; bu yöntemle `CLAUDE.md` yüklenmesi ölçülemedi (bkz. K6.md).

## Ertelenen bulgular

- MCP araç şemaları bağlamı büyütüyor: B koşusunda ilk tur `cache_creation_input_tokens` 75 937 (A'da 1 783). `--allowedTools` bunu daraltmıyor (Görev 2).
- `CLAUDE.md` yüklenmesini git deposu olan bir klasörde yeniden ölçmek (tasarımcı proje klasöründe koşacaksa).
- Figma belirtecinin birkaç gün sonra hâlâ çalıştığını K6 planı sırasında denemek.

## İlyas'tan beklenen

- Deneme Figma dosyasında `AI Taslak` sayfasını ve `Deneme` çerçevesini gözle görmek.
- Taslaklarda açılan "Founder OS deneme 2" Figma dosyasını (`fkvQgwxq2rdb4N0qyTkMJP`) saklamak ya da silmek.
- Stitch'te açılan `FounderOS-deneme` projesini (`827403842319977157`, "Faturalar" ekranı) saklamak ya da silmek.

## Mimara sorular

- Tasarımcı aşaması `--safe-mode` olmadan koşmak zorunda (bayrak `--mcp-config` sunucularını da kapatıyor). `bridge/AGENTS.md` kural 10 tasarımcı için nasıl yazılsın?
- Dosya kapsamı sunucuda sınırlı değil. Koşu sonrası `fileKey` denetimi köprüde mi olsun, aşama ihlalde ret mi alsın?
- Figma ve Stitch aynı koşuda mı, ayrı aşamalarda mı? Her sunucu bağlama kendi şema yükünü getiriyor (ikisi birlikte ~74 bin token).
