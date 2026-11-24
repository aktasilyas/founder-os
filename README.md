# Founder OS

Fikirden sıradaki işe: tek kullanıcılı, yerel çalışan odak aracı. Ayrıntılar için `AGENTS.md` ve `docs/`.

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
