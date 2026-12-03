# Founder OS

Tek kurucunun fikirlerini bir ajan takımıyla ürüne çeviren sistem: köprü (`bridge/`) ve mobil uygulama (`mobile/`). Harita: `AGENTS.md`. Yetki ve protokol: `docs/yonetim/ISLETIM.md`. Köprü ve mobil için geri yükleme, derleme ve test komutunun tek kaynağı `.github/ci/` altındaki betiklerdir.

Aşağıdaki kurulum kökteki dondurulmuş web uygulaması içindir (yalnız okunur).

## Kurulum

Node 22 ya da üstü gerekir.

```bash
npm install
npm run dev
```

Uygulama http://localhost:3000 adresinde açılır.

## Test

```bash
npm run typecheck
npm test
```

## Veritabanı

SQLite dosyası varsayılan olarak `./data/founder-os.db` konumundadır; `FOUNDER_OS_DB` ortam değişkeniyle değiştirilebilir (bkz. `.env.example`). İlk açılışta klasör ve dosya oluşturulur, migration'lar uygulanır. `data/` repoya girmez.
