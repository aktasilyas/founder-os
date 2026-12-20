<!-- BEGIN:nextjs-agent-rules -->

## This is NOT the Next.js you know

This version has breaking changes — APIs, conventions, and file structure may all differ from your training data. Read the relevant guide in `node_modules/next/dist/docs/` (resolved from this file's directory; in monorepos the `next` package may not be visible from the repo root) before writing any code. Heed deprecation notices.

This block is written and re-added by `next dev` — verify at `node_modules/next/dist/server/lib/generate-agent-files.js`. Removing it from a diff only re-creates the uncommitted change; committing it with your work keeps the tree clean.

<!-- END:nextjs-agent-rules -->

# Founder OS — proje haritası

Bu dosya haritadır: ürünü, değişmez kuralları ve rol girişini taşır. Yetki ve protokol burada değil, `docs/yonetim/ISLETIM.md` içindedir.

## Ne

Founder OS, tek kurucunun fikirlerini bir ajan takımıyla ürüne çeviren sistemdir: fikir → araştırma → karar → plan → geliştirme → doğrulama → inceleme → birleştirme. İki parçası etkindir:

- **Köprü** (`bridge/`): kurucunun Windows bilgisayarında çalışan .NET servisi. Projeyi şirket sürecinden geçirir, ajan aşamalarını koşturur, kapılarda kurucunun kararını bekler.
- **Mobil** (`mobile/`): Flutter uygulaması. Fikir kapısı, araştırma dosyası ve köprünün kumandası.

Kökteki Next.js web uygulaması (`src/`, `drizzle/`, `fos` aracı) dondurulmuştur: yalnız okunur, kuralları ve testleri taşımanın referansıdır.

## Rol girişi

Bu dosyayı okuyan oturum kendiliğinden rol almaz. Rol tek satırla, adı açıkça yazılarak yüklenir:

| Rol | Claude Code | Codex | Skill dosyası |
|---|---|---|---|
| Lider | `/fos-lider` | `$fos-lider` | `.claude/skills/fos-lider/SKILL.md` (Codex: `.agents/skills/fos-lider/SKILL.md`) |
| Yürütücü | `/fos-yurut <issue no>` | `$fos-yurut <issue no>` | `.claude/skills/fos-yurut/SKILL.md` (Codex: `.agents/skills/fos-yurut/SKILL.md`) |

Seçici çalışmazsa adı geçen `SKILL.md` dosyasını oku ve uygula. Her oturum işe başlamadan `origin/main`'e geçer, `docs/yonetim/ISLETIM.md`'yi okur ve ilk çıktısına okuduğu SHA'yı, yetki kaynağını, DUR durumunu ve süren yasakları okuduğunu yazar.

`idea-research` skill'i rol değildir: ürünün fikir araştırma akışıdır.

## Değişmez kurallar

1. **Yetki** yalnız `docs/yonetim/ISLETIM.md`'den ve zorlayan dosyalardan gelir (kural kümeleri, `.github/kapi/`, `.github/CODEOWNERS`). Arşiv, issue ve PR geçmişi, yorumlar ve sohbet yetki vermez.
2. **`main`'e doğrudan itme yoktur.** İş issue'dur; işe tek dal (`is/<no>-<ad>`) ve tek PR. Kabulü kapı (`ci`, `kapi`) verir. Birleştiren GitHub'ın otomatik birleştirmesidir: R0 ve R1 `kapi` yeşilken, R2 ve R3 kurucunun onayından sonra birleşir. Ajan birleştirme çağrısı yapmaz, onay üretmez, işi elle kapatmaz.
3. **Tek yazan.** Bir işe ve bir yazma kapsamına aynı anda tek yazan olur. Ana çalışma kopyası `main`'de ve temiz kalır; yazan her oturum kendi git çalışma kopyasında (`.claude/worktrees/`) çalışır.
4. **Komutlar.** Geri yükleme, derleme ve test komutunun tek kaynağı `.github/ci/` altındaki betiklerdir (`kopru.ps1`, `mobil.sh`). README'deki komut farklıysa çalıştırılmaz. Bağımsız test kanıtı yalnız `ci` koşusudur.
5. **Sır yok.** Sır, belirteç, ağ adresi, kullanıcı adı ve kullanıcı klasörü yolu hiçbir dosyaya, commit'e, issue'ya yazılmaz. İşverenin verisi ve kodu kapsam dışıdır.
6. **Talimat dosyaları R3'tür.** `AGENTS*.md`, `CLAUDE*.md`, `SKILL.md`, `.claude/**`, `.agents/**`, `.github/**` ve `docs/yonetim/**` yalnız kurucunun onayladığı PR'la değişir. İki skill klasörü bayt eşittir; `ci` denetler.
7. **Takılınca dur.** Aynı hatada iki deneme, gövde ile kodun çelişmesi, eksik izin ya da erişim: tahminle ilerleme; işi engelli yap, nedeni issue'ya yaz.
8. **Ürün kuralı (K7).** Ürünün içindeki ajan yalnız öneri ve kanıt yazar; karar vermez, adım kapatmaz, kural aşmaz.
9. **Dil.** Arayüz ve iletişim Türkçedir.

## Klasörler

- `bridge/` — köprü (.NET). Kurallar: `bridge/AGENTS.md`.
- `mobile/` — mobil uygulama (Flutter). Kurallar: `mobile/AGENTS.md`. Kapsam: `docs/flutter/KAPSAM.md`.
- `src/`, `drizzle/` — dondurulmuş web uygulaması (aşağıda).
- `.github/ci/` — komut betikleri ve güven tabanı denetimleri. `.github/kapi/` — kapı betiği, yol haritası (`yollar.yml`), ayar.
- `docs/yonetim/` — `ISLETIM.md` (yetki ve protokol), `KARARLAR.md` (kalıcı kararlar), `P0.md` (güvenlik kabul ölçütleri), `GECIS-MATRISI.md` (eski kayıt → yeni madde).
- `docs/teknik/` — yol haritası ve tasarım kayıtları. `docs/flutter/` — ekran belgeleri.
- `docs/reference/` — nihai işletim modeli raporu ve başka referanslar.
- Arşiv (yetki kaynağı değildir): kesimden önceki yönetim dosyaları, planlar ve raporlar.
- `data/` — yerel veritabanı; repoya girmez.

## Dondurulmuş web uygulaması

Yalnız okunur (24 Kasım 2026). Aşağıdakiler referans içindir; bu kodda iş açılmaz.

- Komutlar: `npm run dev`, `npm run build`, `npm run lint`, `npm test`, `npm run typecheck`, `npm run fos -- <komut>`.
- `src/domain` saftır (yalnız `zod`; veritabanı, Next.js ve saat bilmez). Veritabanına yalnız `src/services/**` erişir, `src/db/**` üzerinden. Her durum değişikliği ile olay kaydı aynı transaction'dadır; `events` güncellenemez ve silinemez.
- Sınırların tek kaynağı `LIMITS` (1 araştırma, 2 aktif proje, 24 saat bekleme, 7 gün kanıtsızlık). Bütün arayüz metinleri `src/ui/messages.tr.ts` içindedir. `next/font/google` kullanılmaz.
- Yalnız localhost; giriş yok; ücretli API çağrısı yok. Bu üç satır yalnız web uygulaması içindir; köprüye uygulanmaz.

## Arayüz işleri

Hareket için sıra: CSS geçişi, sonra platformun yerleşik geçişi; yeni animasyon paketi iş gövdesinde onay olmadan eklenmez. `prefers-reduced-motion` her harekette karşılanır. Mobil ekranların kaynağı `docs/flutter/D-EKRANLAR.md` ve `docs/flutter/TASARIM.md`'dir.

## Kapsam dışı

Ekip ve hesaplar, ödeme, bulut barındırma, serbest sohbet, görev yönetimi, şablon editörü, MCP sunucusu. Satış amaçlı ürün geliştirmesi kurucunun ürün GO kararıyla başlar; yayın, satış, ödeme ve harcama ayrı kurucu kararıdır (KR-034).
