# K6 deneme raporu

Plan: `docs/superpowers/plans/2026-11-26-k6-deneme.md`. Bulgular: `bridge/spike/K6.md`. Örnekler: `bridge/spike/samples/k6-*.jsonl`.

## Durum

sürüyor

## Kaldığı yer

- Son biten: Görev 4 (sınırlar). Görev 1–4 commit'leri `docs(bridge): k6 spike task …`.
- Sıradaki: Görev 5 (Stitch).
- Yarım kalan iş: yok.

## Plandan sapmalar

- `claude -p ... --tools "" "<istem>"` biçiminde istem `--tools` değeri sanıldı (`was read as a value of --tools, not as a prompt`). İstem `--` sonrasına alındı: `claude -p <bayraklar> -- "<istem>"`.
- `STITCH_API_KEY` bu Code oturumunun ortamında yoktu (kullanıcı değişkeni olarak tanımlı, oturum daha önce açılmış). Deneme betiği değeri her koşuda kullanıcı ortamından okuyup yalnız çocuk sürece verdi; değer hiçbir dosyaya yazılmadı.
- Görev 4 ret denemesi iki kez koşuldu: plandaki istem ("generate_image aracıyla bir görsel üret") dosya anahtarı vermediği için model `generate_image`'ı hiç çağırmadı; ikinci istemde dosya anahtarı verildi. Dosya kapsamı denemesi de iki biçimde: istemde "yalnız ilk dosya" kısıtıyla (model çağırmadı) ve kısıtsız (sunucu ölçümü).
- Görev 1 sızıntı denetimine çalışma klasörüne konan `CLAUDE.md`, `AGENTS.md` ve `.claude/settings.json` (hook + izin) tuzakları eklendi; koşudan sonra silindi.

## Sorunlar

- Çözülen: istem sırası (yukarıda).
- Açık: `CLAUDE.md` tuzağı kontrol koşusunda (yalıtımsız) da "yok" yanıtı aldı; bu yöntemle `CLAUDE.md` yüklenmesi ölçülemedi (bkz. K6.md).

## Ertelenen bulgular

- MCP araç şemaları bağlamı büyütüyor: B koşusunda ilk tur `cache_creation_input_tokens` 75 937 (A'da 1 783). `--allowedTools` bunu daraltmıyor (Görev 2).

## İlyas'tan beklenen

- Deneme Figma dosyasında `AI Taslak` sayfasını ve `Deneme` çerçevesini gözle görmek; taslaklarda açılan "Founder OS deneme 2" dosyasını (`fkvQgwxq2rdb4N0qyTkMJP`) saklamak ya da silmek.

## Mimara sorular

- Şimdilik yok.
