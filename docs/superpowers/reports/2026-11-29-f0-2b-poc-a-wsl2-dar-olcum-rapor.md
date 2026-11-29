# F0-2b / PoC-A — rapor

Plan: `docs/superpowers/plans/2026-11-29-f0-2b-poc-a-wsl2-dar-olcum.md` (r2). Issue: #16. Yetki: Y-022. Dal: `is/16-f0-2b-poc-a`. Ölçüm belgesi: `bridge/spike/F0-2b-PoC-A.md`.

## Durum

**Takıldı** — Görev 1, ön koşul 3 tutmadı: oturum ortamında belirteç değişkenleri var (adlar ölçüm belgesinde; değer okunmadı). Plan "varsa dur" der. Kritik işlem yapılmadı; sistem değişmedi.

## Kaldığı yer

- Son biten: iskelet `69ad24d`; Görev 1'in "önce" kaydı (salt okunur) belgede.
- Sıradaki: mimarın kararı (aşağıda soru). Sonra Görev 1'in kalanı: `<deney-kök>` yeri, `wsl --help` biçimleri.
- Yarım kalan: Görev 1 (ön koşul 3 tutmadı).

## Ölçüm

- Başlangıç: 29 Kasım 2026.
- Kurucu "evet" sayısı (kritik işlemler): 0.

## Plandan sapmalar

Yok.

## Sorunlar

- Açık: ön koşul 3. Kalıcı kullanıcı ortamında `OPENAI_API_KEY`, `STITCH_API_KEY`, `Bridge__Token`; süreçte `CLAUDE_CODE_MESSAGING_TOKEN` (masaüstü uygulamasının kendisi verir, uygulayan oturumunda kaçınılmaz).

## Ertelenen bulgular

- R1 (planda ertelendi): `root` ile elle bağlama ölçülmedi; belgelenmiş davranış olarak yazıldı.

## İlyas'tan beklenen

- Mimarın kararına göre: ya kalıcı belirteç değişkenlerini kullanıcı ortamından kaldırıp (ya da ölçüm süresince boşaltıp) yeni oturum, ya da mimarın ön koşulu daraltması.

- "Bu makinede işveren verisi yok" beyanı.
- "Başındayım, başla".
- `<deney-kök>` için yer (kullanıcı profili ve depo dışında, yeni ve boş).
- Her kritik işlem (indirme, iki `--import`, iki `--unregister`, kök silme) için ayrı "evet".

## Mimara sorular

1. Ön koşul 3 "ANTHROPIC_API_KEY ve benzeri belirteç değişkeni varsa dur" diyor. `CLAUDE_CODE_MESSAGING_TOKEN` masaüstü uygulamasının her oturuma verdiği süreç değişkeni; plan bunu öngörmemiş, bu koşulla ölçüm hiçbir Code oturumunda başlayamaz. Bu değişken kapsam dışı mı sayılır?
2. Kalıcı üç değişken (`OPENAI_API_KEY`, `STITCH_API_KEY`, `Bridge__Token`): kurucunun ölçüm süresince kullanıcı ortamından kaldırması mı istenir, yoksa `WSLENV` tanımsızken (dağıtıma aktarılmaz) ve D6 bunu ölçecekken koşul daraltılır mı? Önerim: kalıcı üçü ölçüm süresince kaldırılsın (kurucu), uygulamanın süreç belirteci açıkça kapsam dışı yazılsın; D6 her iki dağıtımda bu adların görünmediğini ayrıca kaydetsin.
