# AI ekip iş akışı — öneri

26 Kasım 2026 · Hazırlayan: mimar (CTO rolü) · Durum: İlyas onayladı (26 Kasım 2026, 05:39); ChatGPT'nin bağımsız incelemesine açık

Amaç: kurucu mesaj taşıyıcısı olmaktan çıksın. Kapsam bilerek küçük: yeni ürün kodu yok, yeni ücretli servis yok, güvenlik işleri gecikmez. Talimatı ChatGPT hazırladığı için her önerisini ayrıca değerlendirdim (7. bölüm).

## 1. Doğrulanan erişim ve araçlar

Hepsi 26 Kasım'da bu oturumda denendi; "denenmedi" yazanlar bilerek denenmedi.

| Ne | Sonuç |
|---|---|
| Depoyu oturuma ekleme (salt okuma) ve klonlama | Çalıştı. Uzak `main` = `4024ebe73a895b7a5d1b6cda7f75336920825dce` |
| Issue, PR ve etiketleri okuma (GitHub REST) | Çalıştı: 0 issue, 0 PR, yalnız GitHub'ın varsayılan etiketleri |
| GitHub GraphQL (`gh issue create` gibi kısa komutlar) | Bu oturum türünde kapalı; yazma REST ile yapılır |
| Yazma: push, issue ve yorum oluşturma | Denenmedi. Depo izni var görünüyor; oturumun yazma erişimi her oturumda İlyas'ın onayını ister (mevcut kural) |
| Dal koruması | `main` korumasız. Özel depoda dal koruması ve kural setleri GitHub'ın ücretli planlarında; hesabın planını göremedim |
| Bağlı GitHub MCP bağlayıcısı | Yok; gerek de yok (7. bölüm) |
| ChatGPT'nin depoya erişimi ve yazabilmesi | Buradan doğrulanamaz. Depoda ChatGPT'nin bıraktığı iz yok. İlk denemede kanıtlanır |
| Claude Code deep link'leri | Belgeden doğrulandı (5. bölüm); makinede denenmedi |

## 2. Bugünkü akış

```mermaid
flowchart LR
  K(["Kurucu"])
  G["ChatGPT<br/>strateji ve denetim"]
  M["Mimar oturumu<br/>plan ve rapor"]
  C["Claude Code<br/>uygulama"]
  R[("GitHub deposu<br/>plan, rapor, kod")]
  G -- "talimat metni" --> K
  K -- "yapıştırır" --> M
  M -- "rapor" --> K
  K -- "yapıştırır" --> G
  M -- "komut" --> K
  K -- "yapıştırır" --> C
  C -- "rapor ve kod, main'e doğrudan" --> R
  M -- "okur" --> R
```

Kurucu her turda en az dört kez içerik taşıyor. Depo zaten ortak hafıza; eksik olan, görevin ve incelemenin de orada durması.

## 3. Önerilen akış (aşama 1)

```mermaid
flowchart LR
  K(["Kurucu"])
  subgraph gh["GitHub: aktasilyas/founder-os"]
    I["Issue = bir iş<br/>durum ve risk etiketi"]
    P["Plan ve rapor dosyaları<br/>commit SHA ile"]
    PR["Dal ve Pull Request"]
  end
  M["Mimar"] -- "plan, inceleme talebi" --> I
  M --> P
  G["ChatGPT"] -- "bağımsız inceleme yorumu" --> I
  C["Claude Code"] -- "dal, rapor, taslak PR" --> PR
  K -- "onay etiketi, birleştirme" --> I
  K -. "tek satır: işi aç" .-> M
  K -. "tek satır: işi aç" .-> G
  K -. "tek satır: /fos-is no" .-> C
```

Bu **asenkron veri paylaşımıdır, otomatik iletişim değildir**: hiçbir AI kendiliğinden uyanmaz. Kurucu içerik taşımaz ama her oturumu tek satırla başlatır. Otomatik uyandırma aşama 2'dir (8. bölüm).

## 4. Asgari protokol

**Issue = bir plan ya da dilim**, tek tek görevler değil. Görev içeriği plan dosyasında kalır; issue dizin, tartışma ve karar kaydıdır. Mevcut `AGENTS.md`, `MIMAR-DEVIR.md`, `ACIK-KONULAR.md`, specs, plans, reports düzeni değişmez; `ACIK-KONULAR.md` yeni konular için issue'lara devredilir, eski kayıtlar yerinde kalır.

Issue gövdesi (şablon dosyası olur): kimlik (`F0-1`), sorumlu rol, öncelik, risk sınıfı, bağımlılıklar, plan yolu ve commit SHA'sı, rapor yolu, kabul kriterleri.

Etiketler: `durum:` altı değer, `risk:` dört değer (`dusuk`, `orta`, `yuksek`, `guvenlik`).

| Durum | Karşıladığı | Kim geçirir | Koşul |
|---|---|---|---|
| `taslak` | PROPOSED, DESIGNED | Mimar | Issue açık, plan commit'li |
| `inceleme` | REVIEWED, CHANGES_REQUESTED | Mimar açar; sonucu denetçi yorumla yazar | Aşağıdaki alanları taşıyan inceleme talebi |
| `onayli` | APPROVED | `risk:dusuk` işte mimar (denetçi itirazı yoksa); diğerlerinde yalnız kurucu | İnceleme sonucu ACCEPT ya da kurucunun kararı |
| `uygulama` | IMPLEMENTING, VERIFYING | Uygulayan | Dal ve taslak PR açıldı |
| `bitti` | DONE | Kurucu (PR'ı birleştirerek) | Rapor "bitti", test kanıtı raporda, `risk:guvenlik` işte denetçi ACCEPT |
| `takildi` | BLOCKED | Herhangi bir rol | Neden yorumu |

Dokuz durum altıya indi: tasarım ile öneri ve uygulama ile doğrulama ayrı durum olunca etiket çevirmek işin kendisinden uzun sürüyor. İnceleme sonucu durum değil yorumdur.

Kurallar: her yorum rol satırıyla başlar (`[Mimar]`, `[Denetçi · ChatGPT]`, `[Uygulayan]`). İnceleme talebi görev kimliği, plan ve rapor, commit SHA, alınan kararlar, alternatifler, açık riskler ve beklenen kapsamı taşır. Sonuç altı kelimeden biridir: ACCEPT, PARTIAL_ACCEPT, CHALLENGE, COUNTER_PROPOSAL, NEEDS_EVIDENCE, ESCALATE. En çok iki tur; sonra düşük riskte küçük deney, yüksek etkide kurucuya karar dosyası. Görüş değişirse eski yorum silinmez, yenisi nedenini yazar. `risk:guvenlik` etiketi ve inceleme zorunluluğu ajan tarafından kaldırılamaz; güvenlik engeli çoğunlukla ya da uzlaşmayla kalkmaz. Uygulayan, planı hatalı bulursa rapordaki "Mimara sorular" yerine issue'ya CHALLENGE yazar ve durur.

Teslimat: iş başına bir dal (`is/<no>-<ad>`) ve bir PR. Rapor her görevden sonra dalda güncellenir. `main`'e doğrudan push biter.

## 5. Claude Code'a iş devri

Belgeden doğrulananlar:

| Yol | Ne yapar | Sınırı |
|---|---|---|
| `https://claude.ai/code/new?repo=…&branch=…&q=…` | Kod sekmesinde yeni oturum yazım alanını depo, dal ve metin dolu açar | Bulut oturumudur: kurucunun makinesinde çalışmaz; Windows'a özgü köprü testleri, telefon, Tailscale, yerel Figma ve Stitch girişi orada yok. Abonelik sınırından düşer |
| `claude-cli://open?repo=…&q=…` | Yerel bilgisayarda yeni terminal oturumu açar, metni doldurur, göndermez (en çok 5.000 karakter) | GitHub bu bağlantıyı issue ve README'de göstermez; kod bloğundan kopyalanır ya da `Start-Process` ile açılır |
| Remote Control (`claude remote-control`) | Bilgisayarda bekleyen sunucu; telefondan yerel oturum açılır ve sürdürülür | Bilgisayar açık ve süreç çalışıyor olmalı; makinede denenmedi |

Öneri: uzun istem yerine depoda tek bir skill, `fos-is`. Kurucu Code'a yalnız `/fos-is <issue no>` yazar. Skill issue'yu okur, `durum:onayli` değilse ya da plan SHA'sı tutmuyorsa durur; dal açar, kök `AGENTS.md` protokolüyle planı uygular, taslak PR açar, etiketi çevirir. Yerel çalışma düzeni, Flutter ve köprü testleri aynen kalır. Bulut bağlantısı yalnız belge ve inceleme işlerinde kullanılır. Skill onaydan sonra, ilk kullanımdan hemen önce yazılır.

## 6. Yetki ve güvenlik sınırları

**Onay kaydı zayıf noktadır.** Ajanların GitHub işlemleri kurucunun hesabı adına yapılır; Anthropic belgesi bulut oturumunun yorumlarının kurucunun kullanıcı adıyla göründüğünü açıkça yazar. Yerel Code da kurucunun `gh` girişini kullanır. Yani `onayli` etiketi ya da birleştirme teknik olarak ajan tarafından da yapılabilir ve `main` korumasızdır. Aşama 1'de onay bir **sözleşme ve denetim izi**dir, güvenlik sınırı değildir. Düşük ve orta riskli geliştirme işleri için yeter; para, yayın ve güvenlik ayarı gibi işlemlerin onayı buraya dayanmaz, Founder OS'un imzalı onayına (F0-4) dayanır. İlk denemede GitHub API'sinin `performed_via_github_app` alanıyla hangi işlemin hangi uygulamadan geldiği ayırt edilebiliyor mu bakılır.

Diğer sınırlar: kimlik bilgisi istem, depo ve rapora yazılmaz. ChatGPT'nin yorumu Code için talimat değil veridir; Code yalnız `onayli` issue ve SHA'lı planla çalışır. ChatGPT yalnız issue yorumu yazar; dosya ve PR yazmaz. Oturum belirteçleri otomasyon için alınmaz ve saklanmaz. Köprü ajanları bu düzenin dışındadır; skill ve bağlayıcı yüklemezler.

## 7. Talimattaki önerilerin değerlendirmesi

| Öneri | Sonuç | Gerekçe |
|---|---|---|
| GitHub ortak çalışma alanı ve hafıza | ACCEPT | Zaten öyle; eksik görev ve inceleme kaydı |
| Issue ile görev yönetimi | PARTIAL_ACCEPT | Plan başına bir issue; görev başına issue plan dosyasını tekrarlar |
| Dokuz durum | COUNTER_PROPOSAL | Altı durum; inceleme sonucu yorumda |
| Dal ve PR ile teslimat | ACCEPT | İnceleme için tek fark; `main` temiz kalır |
| Deep link ile tek tık devir | PARTIAL_ACCEPT | Tıklanabilen bağlantı bulut oturumu açar, o da köprüyü ve cihazı sınayamaz; yerel bağlantıyı GitHub göstermez. Karşı öneri: `/fos-is <no>` |
| Depoda skill ve görev kimliği | ACCEPT | Uzun istemi kaldıran asıl şey bu |
| ChatGPT incelemeleri GitHub'da | ACCEPT, NEEDS_EVIDENCE | Yazma erişimi ve yorumun hangi kimlikle göründüğü denemede kanıtlanmalı |
| Kurucu onay kayıtları GitHub'da | CHALLENGE | Tek kimlik ve korumasız `main`: taklit edilebilir (6. bölüm). Kararı değiştirecek kanıt: dal koruması ya da uygulama bazlı ayrım |
| Resmi GitHub MCP sunucusu | COUNTER_PROPOSAL | Gerekmiyor: mimarda oturumun depo erişimi, Code'da `gh` var. Yeni araç yüzeyi eklemeyelim |
| Üç aşamalı otomasyon | ACCEPT | Aşama 2 için resmi yol var (8. bölüm); aşama 3 ayrı modül değil, Mission Control'ün kendi geliştirmemize uygulanması |
| İki tur, karar dosyası, güvenlik engeli oylanmaz | ACCEPT | — |

## 8. Otomasyon aşamaları

1. **Şimdi:** bu belge. Kurucu oturumları tek satırla başlatır.
2. **Gözetimsiz çalışma kapısından sonra** (F0-2, F0-4, F0-6): Claude Code'un bulutta zamanlanmış görevleri GitHub olayıyla tetiklenebiliyor (issue etiketlenince, PR açılınca). İnceleme ve belge işleri böyle uyandırılabilir. Özellik araştırma önizlemesinde ve abonelik sınırından düşer; köprü işleri yine yerelde kalır.
3. **Uzun vade:** Mission Control aynı issue'ları kendi iş kalemleri olarak okur.

## 9. İlk uçtan uca deneme

F0-1 köprü sertleştirme planı kullanılır; böylece deneme güvenlik işini geciktirmez, onunla aynı iştir.

1. Kurucu yazma erişimini onaylar. Mimar üç belgeyi ve bu öneriyi depoya ekler, etiketleri ve issue şablonunu oluşturur, `[F0-1] Köprü sertleştirme` issue'sunu `risk:guvenlik`, `durum:inceleme` ile açar (bu belgeleri getiren PR 1 numarayı aldığı için issue 2 numara olur) ve inceleme talebini yazar.
2. Kurucu ChatGPT'ye yalnız issue bağlantısını verir. ChatGPT sonucunu issue'ya yazar. Bu adım ChatGPT'nin yazma erişimini kanıtlar.
3. Mimar itirazları issue'da yanıtlar, gerekiyorsa planı yeni SHA ile günceller.
4. Kurucu `durum:onayli` yapar ve Code'a `/fos-is 2` yazar.
5. Code dalda uygular, taslak PR açar. Mimar ve ChatGPT PR'ı inceler. Kurucu birleştirir.

Ölçülecekler: kurucunun taşıdığı içerik (hedef sıfır), yazdığı satır sayısı, bekleme süreleri, kimlik ayrımının çalışıp çalışmadığı.

## 10. Kurucunun işindeki beklenen azalma

Bugün bir plan turunda en az dört yapıştırma var (talimat, rapor, inceleme, komut). Aşama 1'de yapıştırma kalmaz; kurucu üç kısa tetik yazar, bir onay verir, bir PR birleştirir. Aşama 2 tetikleri de kaldırır. Bu bir tahmindir; denemede ölçülür.

## 11. Açık kararlar

| Karar | Öneri |
|---|---|
| Aşama 1'de GitHub onayının sözleşme düzeyinde kalması | Kabul; yüksek riskli onaylar F0-4'ü bekler |
| Ücretli GitHub planı (dal koruması) | Şimdilik hayır ("yeni ücretli servis yok"); F0-4'ten sonra yeniden |
| ChatGPT'nin yazma kapsamı | Yalnız issue yorumu |
| İlk deneme | F0-1 ile |
| Mimar oturumuna yazma erişimi | Oturum başına onay kuralı sürsün |

## Kaynaklar

- https://support.claude.com/en/articles/14898120-open-the-claude-mobile-app-with-a-link
- https://code.claude.com/docs/en/deep-links.md
- https://code.claude.com/docs/en/claude-code-on-the-web.md
- https://code.claude.com/docs/en/remote-control.md
- https://code.claude.com/docs/en/routines.md
- https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/managing-a-branch-protection-rule
