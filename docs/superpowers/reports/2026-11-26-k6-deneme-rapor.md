# K6 deneme raporu

Plan: `docs/superpowers/plans/2026-11-26-k6-deneme.md`. Bulgular: `bridge/spike/K6.md`. Örnekler: `bridge/spike/samples/k6-*.jsonl`.

## Durum

sürüyor

## Kaldığı yer

- Son biten: Görev 1 (yalıtım ve MCP).
- Sıradaki: Görev 2 (Figma okuma).
- Yarım kalan iş: yok.

## Plandan sapmalar

- `claude -p ... --tools "" "<istem>"` biçiminde istem `--tools` değeri sanıldı (`was read as a value of --tools, not as a prompt`). İstem `--` sonrasına alındı: `claude -p <bayraklar> -- "<istem>"`.
- `STITCH_API_KEY` bu Code oturumunun ortamında yoktu (kullanıcı değişkeni olarak tanımlı, oturum daha önce açılmış). Deneme betiği değeri her koşuda kullanıcı ortamından okuyup yalnız çocuk sürece verdi; değer hiçbir dosyaya yazılmadı.
- Görev 1 sızıntı denetimine çalışma klasörüne konan `CLAUDE.md`, `AGENTS.md` ve `.claude/settings.json` (hook + izin) tuzakları eklendi; koşudan sonra silindi.

## Sorunlar

- Çözülen: istem sırası (yukarıda).
- Açık: `CLAUDE.md` tuzağı kontrol koşusunda (yalıtımsız) da "yok" yanıtı aldı; bu yöntemle `CLAUDE.md` yüklenmesi ölçülemedi (bkz. K6.md).

## Ertelenen bulgular

- MCP araç şemaları bağlamı büyütüyor: B koşusunda ilk tur `cache_creation_input_tokens` 75 937 (A'da 1 783). Görev 2'de izin listesinin bunu daraltıp daraltmadığına bakılacak.

## İlyas'tan beklenen

- Şimdilik yok.

## Mimara sorular

- Şimdilik yok.
