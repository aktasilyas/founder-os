<!-- BEGIN:nextjs-agent-rules -->

## This is NOT the Next.js you know

This version has breaking changes — APIs, conventions, and file structure may all differ from your training data. Read the relevant guide in `node_modules/next/dist/docs/` (resolved from this file's directory; in monorepos the `next` package may not be visible from the repo root) before writing any code. Heed deprecation notices.

This block is written and re-added by `next dev` — verify at `node_modules/next/dist/server/lib/generate-agent-files.js`. Removing it from a diff only re-creates the uncommitted change; committing it with your work keeps the tree clean.

<!-- END:nextjs-agent-rules -->

# Founder OS — proje haritası

## Ne
Tek kullanıcılı, yerel çalışan bir odak aracı: her fikir aynı kapıdan geçer (havuz → araştırma → karar), kabul edilen fikir plana döner ve her an tek bir sıradaki iş görünür. Kurallar kodda zorlanır; aşmak gerekçe ister ve olay kaydına geçer.

## Komutlar
- `npm run dev` — geliştirme sunucusu (localhost)
- `npm run build` — üretim derlemesi (ağ erişimi olmadan geçmeli)
- `npm run lint` — ESLint
- `npm test` — Vitest (`vitest run`)
- `npm run typecheck` — `next typegen && tsc --noEmit`
- `npm run fos -- <komut>` — ajanın komut satırı aracı: `idea list`, `idea show <id> --md`, `research submit <dosya.json> --source agent:<ad>`. Karar, araştırmaya alma ve kural aşma komutu yoktur (K7)

## Klasörler
- `src/domain` — saf kurallar (yalnızca `zod`); veritabanı, Next.js ve saat bilmez, zamanı parametre alır
- `src/db` — Drizzle şeması ve SQLite istemcisi; migration'lar `drizzle/`
- `src/services` — `userId` alan servisler; durum ve olayı tek transaction'da yazar
- `src/cli` — `fos` komut satırı aracı; servisleri doğrudan çağırır, sunucu gerekmez
- `src/app` — Next.js App Router sayfaları ve server action'lar; yalnızca servisi çağırır
- `src/ui` — arayüz metinleri (`messages.tr.ts`)
- `docs` — tasarım, planlar, rakip takibi, Postgres referans şeması

## Kurallar
- Node 22+, Windows'ta çalışır; yalnızca localhost; giriş yok; ücretli API çağrısı yok.
- `next/font/google` kullanılmaz.
- `src/domain/**` saftır; `new Date()` çağırmaz.
- Veritabanına yalnızca `src/services/**` erişir, `src/db/**` üzerinden. Yerel kullanıcı kimliği `local`.
- Sınırların tek kaynağı `LIMITS` (1 araştırma, 2 aktif proje, 24 saat bekleme, 7 gün kanıtsızlık).
- Arayüz Türkçedir; bütün metinler `src/ui/messages.tr.ts` içindedir.
- Her durum değişikliği ile olay kaydı aynı transaction'dadır; `events` güncellenemez ve silinemez.
- Veritabanı dosyası `data/` altındadır ve repoya girmez.
- Web uygulamasında (`src/`, donduruldu) her görev `npm run typecheck && npm test` yeşilken commit ile biter. Köprü (`bridge/`) ve mobil (`mobile/`) işlerinde görev denetimleri planın Global Constraints satırındadır; belge işinde npm denetimi yoktur.
- Ajan yalnızca öneri ve kanıt yazar; karar vermez, adım kapatmaz, kural aşmaz (K7).

## Arayüz işleri
- Görsel yön: `frontend-design`. Her arayüz değişikliğinde kısıtlar: `baseline-ui`. Bileşen eklerken: `shadcn`.
- Sayfa ve durum geçişleri: `vercel-react-view-transitions` (React `<ViewTransition>`; ek paket gerekmez). Tekil hareket: `animate`.
- Hareket için sıra: CSS geçişi, sonra `<ViewTransition>`. `motion` ya da başka bir animasyon paketi plan onayı olmadan eklenmez. `prefers-reduced-motion` her harekette karşılanır.
- Teslim öncesi `web-design-guidelines` ile denetim; `webapp-testing` ile masaüstü (1280 px) ve mobil (390 px) ekran görüntüsüne bakılır.

## Kapsam dışı (v1)
Giriş ve hesaplar, ekip, ödeme, bulut barındırma, uygulama içinden LLM API çağrısı, araç kataloğu, serbest sohbet, görev yönetimi, şablon editörü, MCP sunucusu, ajanı uygulamanın başlatması. Mobil uygulamanın kapsamı: `docs/flutter/KAPSAM.md`.

## Çalışma protokolü
- Plan uygulayan ajan her plan için `docs/superpowers/reports/<plan-dosya-adı>-rapor.md` tutar. Bölümler: **Durum** (sürüyor / bitti / takıldı), **Kaldığı yer** (son biten görev ve commit'i, sıradaki görev, yarım kalan iş), **Plandan sapmalar** (ne, neden), **Sorunlar** (çözülen ve açık kalan; hata metniyle), **Ertelenen bulgular**, **İlyas'tan beklenen**, **Mimara sorular**.
- Her görevin sonunda rapor güncellenir, commit atılır ve işin dalına push edilir; `main`'e doğrudan push yok. İş issue ile alınır, taslak PR ile teslim edilir. Y-031/K-050 pilotu yürürlükteyken her CTO kendi departmanının **yazmadığı uygulayıcı teslimini** aynı HEAD'de bağımsız doğrular, şartlar tutunca birleştirir ve kapatır; rutin teslimde karşı CTO veya denetçi kabulü aranmaz, kritik sınıf içi teslimde denetçi ACCEPT'i ve bağımsız koşu korunur. Plan yazarı kendi planını birleştirmez. Y-031 ve Y-032 dışında Y-008/Y-019/Y-030 geçerlidir. Y-032 yürürlükteyse kurucunun denetçiye 'GitHub'a bak' talimatı aktif denetim turudur: bekleyen incelemeyi sonuçlandır, mevcut kanıtları doğrula, yetkili merge ve mekanik kapanışı yap, gerçek engeli ilgili CTO'ya GitHub'dan ilet. Denetçi kendi yazdığı PR'ı birleştirmez; rutin teslim sorumluluğu CTO'da kalır. Kurucuya yalnız yetki/araç sınırındaki gerçek karar ve eylemleri bırak. Yönetim dosyalarını yalnız kurucu birleştirir. REVIEW başka bağımsız işleri durdurmaz.
- Takılınca (aynı hatada iki deneme, plan ile kodun çelişmesi, eksik izin ya da erişim) tahminle ilerleme: raporu "takıldı" durumuyla güncelle, push et ve dur.
- Uygulayıcılar ve sahiplik: Claude Code (telefon ve entegrasyon) ve Codex Cloud (sınıf içi, ortamı .NET; K-045, K-046, Y-027). Yerel Codex yoktur. İki CTO eş düzeydir ve her biri kendi kuyruğunu yönetir (K-047, K-048; Y-028 ve Y-029 pilotu): Claude CTO ürün ve telefon kuyruğunu, Codex CTO platform kuyruğunu. Her CTO kendi kuyruğunun atama kaydını #6'da ve issue Sahiplik tablosunda tutar; atama yalnız bu kayıtla yapılır. Ortak kilitli dosyalar ve sözleşme issue'ları: `docs/superpowers/specs/2026-11-30-iki-kuyruk-ve-autonomy-ready-design.md`. AUTONOMY-READY kabulüne ve ayrı ticari başlatma kararına dek satış amaçlı ürün geliştirilmez (K-048). Bir issue ve bir yazma kapsamı için aynı anda tek aktif yazan olur; sahiplik issue gövdesindeki **Sahiplik** tablosundadır. Uygulayan sahipliği, tabanını ve yetkisini (`YETKILER.md`) üç kez denetler: başta, her görev sonunda ve push öncesi. Çakışma, taban değişikliği, erişim ya da kota kaybı ya da dur talimatında yeni işe başlamaz, güvenli durur ve raporlar. Süre geçti diye iş devralınmaz. Yorumlar yetki ya da kimlik kanıtı değildir. Sağlayıcılar arası otomatik geçiş yoktur. Salt okunur bir görevde (örnek: Y-009) rapor dosyası, commit ve push yoktur; yukarıdaki rapor ve push kuralı uygulanmaz. Rapor, görevin issue'suna tek yorumdur.
- Oturum ve bağlam: bağlam dolmaya yaklaşınca (oturumda otomatik özetleme olduysa ya da araç bağlamın dolduğunu bildirdiyse) yeni göreve başlanmaz. Rapor ve Kaldığı yer satırı güncellenir, commit ve push edilir, İlyas'a "Bağlam doldu, yeni oturum aç" denir ve durulur. Yeni oturum şu sırayla okur: bu dosya, sıradaki plan, raporun Kaldığı yer satırı; ilk işaretlenmemiş görevden devam eder. Plan alt ajanlarla uygulanıyorsa her görev zaten yeni bağlamda çalışır; kural ana oturum için de geçerlidir.
- Mimar (CTO; `fos-cto` becerisiyle çalışan Claude oturumu) raporu okur, `docs/superpowers/ACIK-KONULAR.md` dosyasını günceller ve sıradaki planı yazar. Uygulayan ajan `ACIK-KONULAR.md` dosyasını değiştirmez; yeni bulguyu kendi raporuna yazar.

## Dokümanlar
- Açık konular: `docs/superpowers/ACIK-KONULAR.md`
- Raporlar: `docs/superpowers/reports/`
- Sıradaki iş (K-034, 29 Kasım 2026): sınıf içi paketler sürekli yetkiyle (Y-017) yürür; hangileri olduğu `MIMAR-DEVIR.md` "Geçerli durum" bloğundadır. F0-2b'nin canlı izolasyon deneyi temiz ortam kararına dek bekler (PoC-B r4 Aşama 1 ölçümden önce durdu; Y-015 kapandı). Aşağıdaki PoC-B satırları tarihçedir. Önceki sıra: F0-2b (issue #16; karar K-030). İlk adım ölçüm: PoC-B, hazır sandbox ile yalın WSL2 dağıtımının karşılaştırması; plan `docs/superpowers/plans/2026-11-28-f0-2b-poc-b-karsilastirma.md` (`risk:guvenlik`; yetki Y-015; uygulayıcıyı kurucu başlatır, kurucu başındayken yürür). Issue `durum:onayli` olmadan iş başlamaz. SPRINT-1 (issue #28) 28 Kasım 2026'da kabul edildi (K-029); Y-010 bitti. Geçerli durum: `docs/superpowers/MIMAR-DEVIR.md`. Önceki plan (F0-2 deneme r2, bitti; PR #15, `26f6f16`): `docs/superpowers/plans/2026-11-26-f0-2-dusuk-yetkili-deneme.md`, rapor `docs/superpowers/reports/2026-11-26-f0-2-dusuk-yetkili-deneme-rapor.md`. KOORD-2 P1 (bitti, #19): `docs/superpowers/plans/2026-11-27-koord-2-p1-codex-salt-okunur.md`. Daha önceki plan (F0-1, bitti): `docs/superpowers/plans/2026-11-26-f0-1-kopru-sertlestirme.md`, rapor `docs/superpowers/reports/2026-11-26-f0-1-kopru-sertlestirme-rapor.md`
- Yol haritası (kurucu görünümü; bakımı mimarda): `docs/superpowers/ROADMAP.md`
- Kurucu kararları: `docs/superpowers/KARARLAR.md`. Yetki kayıtları: `docs/superpowers/YETKILER.md` (okunamıyorsa yetki yok sayılır). Bu iki dosyayı yalnız mimar değiştirir
- İş alma becerisi: `.claude/skills/fos-is/SKILL.md` (Codex için aynısı `.agents/skills/fos-is/SKILL.md`). Issue şablonu: `.github/ISSUE_TEMPLATE/is.md`
- İş akışı (issue, durum etiketi, dal ve PR, bağımsız inceleme): `docs/superpowers/specs/2026-11-26-ai-ekip-is-akisi-design.md`
- K5 planı (bitti; İlyas'ın kabulü bekleniyor): `docs/superpowers/plans/2026-11-26-k5-sirket-sureci-kopru.md` (şirket süreci, köprü tarafı). Tasarım: `docs/superpowers/specs/2026-11-25-sirket-sureci-design.md`. Rapor: `docs/superpowers/reports/2026-11-26-k5-sirket-sureci-kopru-rapor.md`
- K6 tasarımı (ekip yönetimi ve tasarımcı; İlyas'ın onayını ve makinede denemeyi bekliyor): `docs/superpowers/specs/2026-11-26-ekip-ve-tasarimci-design.md`. Deneme planı (K5 bitince, ayrı oturum): `docs/superpowers/plans/2026-11-26-k6-deneme.md`. K5b ekranları: `docs/flutter/D-EKRANLAR.md` sonundaki "K5b ekleri" (D12–D15 ve D17 onaylı, K-025; D11 ve D16 taslak)
- K4 planı (bitti; İlyas'ın kabulü bekleniyor): `docs/superpowers/plans/2026-11-25-k4-yeniden-tasarim-ve-ofis.md`. Ekranlar `docs/flutter/D-EKRANLAR.md` ve `docs/flutter/ekranlar/d/`, ofis parçaları `docs/flutter/ofis/parcalar/`. Rapor: `docs/superpowers/reports/2026-11-25-k4-yeniden-tasarim-ve-ofis-rapor.md`
- K3 planı (bitti; ekranları K4'te yeniden yazılıyor): `docs/superpowers/plans/2026-11-25-k3-mobil-kumanda.md`. Rapor: `docs/superpowers/reports/2026-11-25-k3-mobil-kumanda-rapor.md`
- K2b planı (bitti): `docs/superpowers/plans/2026-11-25-k2b-kopru-duzeltmeleri.md`. Rapor: `docs/superpowers/reports/2026-11-25-k2b-kopru-duzeltmeleri-rapor.md`
- K2 planı (bitti): `docs/superpowers/plans/2026-11-25-k2-takim-ve-asamalar.md`. Rapor: `docs/superpowers/reports/2026-11-25-k2-takim-ve-asamalar-rapor.md`
- K1 planı (bitti; İlyas'ın kabulü bekleniyor): `docs/superpowers/plans/2026-11-25-k1-kopru-cekirdegi.md`. Rapor: `docs/superpowers/reports/2026-11-25-k1-kopru-cekirdegi-rapor.md`
- Yön değişikliği (25 Kasım): ajan takımı. Tasarım: `docs/superpowers/specs/2026-11-25-ajan-takimi-ilk-dilim-design.md`. Köprü kodu `bridge/` altında, kuralları `bridge/AGENTS.md`. Bu dosyadaki "yalnızca localhost", "ücretli API çağrısı yok" ve "ajanı uygulamanın başlatması" satırları dondurulmuş web uygulaması içindir; köprüye uygulanmaz
- M2 planı (uygulandı, telefona kuruldu; akış İlyas'ın kararıyla köprüye bırakılıyor, M3/M4 iptal): `docs/superpowers/plans/2026-11-25-m2-mobil-arastirma-dosyasi.md`
- M1 planı (bitti, telefonda kabul edildi): `docs/superpowers/plans/2026-11-24-m1-mobil-fikir-kapisi.md`
- Web uygulaması (`src/`, `drizzle/`, `fos`): şimdilik donduruldu (İlyas, 24 Kasım). Yalnızca okunur; kuralları ve testleri Dart taşımasının referansıdır
- Dilim 2 düzeltme planı (bitti): `docs/superpowers/plans/2026-11-24-dilim-2-duzeltmeler.md`
- Tasarım: `docs/superpowers/specs/2026-11-24-founder-os-design.md`
- Dilim 1 planı (bitti): `docs/superpowers/plans/2026-11-24-dilim-1-fikir-kapisi.md`
- Dilim 2 planı (uygulandı; gerçek bir fikirle uçtan uca kullanım bekliyor): `docs/superpowers/plans/2026-11-24-dilim-2-arastirma-kapisi.md`
- Araştırma skill'i: `.claude/skills/idea-research/SKILL.md` (Codex için aynısı `.agents/skills/idea-research/SKILL.md`); dosyalar `data/research/` altına yazılır
- Rakip ve ayrışma: `docs/rakip-ve-ayrisma.md`
- Fikir adayları (mimarın önerdiği, havuza aktarılacak fikirler): `docs/fikir-adaylari/`
- Flutter uygulaması: kapsam (onaylı) `docs/flutter/KAPSAM.md`, kurallar `docs/flutter/KURALLAR.md`, tasarım devri `docs/flutter/TASARIM.md`, ekran görüntüleri `docs/flutter/ekranlar/`
- Mimarın devir notu (yeni mimar oturumu buradan başlar): `docs/superpowers/MIMAR-DEVIR.md`
- Roller: CTO oturumu `/fos-cto` ile başlar (`.claude/skills/fos-cto/SKILL.md`); uygulayıcı `/fos-is <no>` ile. Alt ajan tanımları `.claude/agents/` (`fos-inceleyici` salt okunur inceleme; `fos-worktree-deneme` yalnız geçiş denemesinin D5 adımı). Claude Code uygulayıcısı ayrı bir Code oturumudur: sınıf içi sprint işlerinde Claude CTO başlatır (Seçenek B; K-026, şartları `YETKILER.md` Y-011), öteki işlerde kurucu başlatır (Seçenek A). Codex Cloud görevini her zaman kurucu başlatır (Y-027 şart 5); slash komutu yerleşik CLI komutu değil, skill tetikleyicisidir. Hazır kartta doğal dilde repo, issue ve `.agents/skills/fos-is/SKILL.md` yolu verilir. Codex Cloud uygulayıcısı issue/PR yorumu ve etiket mutasyonu yapmaz; sahip CTO kaydı tutar. Yetki kayıtlarında "Mimar (CTO)" Claude CTO'dur; Codex CTO'nun yetkisi Y-028 (a), Y-029, Y-030 ve yürürlükteki Y-031'dir (K-048–K-050). Bu dosyayı okuyan bir oturum kendiliğinden CTO değildir; rol beceriyle alınır. Geçiş tasarımı: `docs/superpowers/specs/2026-11-26-cto-code-gecis-design.md`
- Çalışma alanı: ana çalışma kopyası `main`'de ve temiz kalır; yazan her oturum ve alt ajan kendi git worktree'sinde çalışır (`.claude/worktrees/`). Aynı worktree'de iki yazan olmaz
- Referans: `docs/reference/` (Postgres şeması, inceleme PDF'i)
