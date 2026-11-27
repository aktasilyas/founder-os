# CTO'nun Claude Code'a taşınması — geçiş tasarımı

26 Kasım 2026 · Hazırlayan: mimar (Chat oturumu); r2: Code'daki CTO · Durum: öneri; denetçi incelemesine ve kurucunun kabulüne açık · Kaynak karar: `KARARLAR.md` K-019

r2 (26 Kasım 2026). Dayanak: denetçinin `GECIS-1/T1` yorumu (PR #11, 7191660000) ve `CTO-OPS/1` yorumu (issue #10, 7191923733). Değişenler:
- `fos-uygulayici` tanımı kaldırıldı. Seçenek B ayrı karar ve ayrı PR ister.
- D5 artık yalnız `Read` ve `Glob` taşıyan `fos-worktree-deneme` ile yapılır.
- Beceri başlangıcı `origin/main`'e bağlandı; beceri `main`'dekiyle aynı değilse oturum salt okunur kalır.
- 5. bölüme sır okuma satırı eklendi.
- 7. bölüme kabul kanıtları ve devir denetim noktası eklendi.

Amaç: CTO ve baş mimar rolü Claude Desktop'ın Chat sekmesinden Code sekmesine taşınır. Kurucu Claude tarafında yalnız Code'daki CTO ile konuşur; Chat ile Code arasında prompt taşımaz. Bu geçiş güvenlik politikasını ve yetkileri **genişletmez**. Yeni orkestrasyon yazılımı yoktur; yalnız Claude Code'un belgeli dosya ve araçları kullanılır.

## 1. Doğrulanan kabiliyetler

"Belgede" resmi belgeden okunduğunu, "hesapta" kurucunun makinesinde ve aboneliğinde denendiğini gösterir. Hesapta doğrulanmayanlar 6. bölümdeki denemeyle doğrulanır; o zamana dek var sayılmaz.

| Kabiliyet | Belgede | Hesapta | Bu tasarımda |
|---|---|---|---|
| `AGENTS.md` proje talimatı olarak okunur (`CLAUDE.md` yoksa; v2.1.277+) | Var | Sürüm 2.1.332 (F0-1 raporu); `/fos-is` oturumu kök `AGENTS.md`'yi kullandı | **`CLAUDE.md` eklenmez.** Tek talimat dosyası `AGENTS.md` kalır; Codex de aynı dosyayı okur. Çift dosya çelişki kaynağıdır |
| Beceriler (`.claude/skills/`) | Var | Doğrulandı: `/fos-is` 26 Kasım'da uçtan uca çalıştı | CTO kimliği bir beceridir: `fos-cto` |
| Özel alt ajanlar (`.claude/agents/`; `tools`, `model`, `skills`, `isolation`) | Var | Denenmedi | `fos-inceleyici` (salt okunur inceleme), `fos-worktree-deneme` (yalnız D5) |
| Worktree yalıtımı (`isolation: worktree`, `.claude/worktrees/`) | Var | Denenmedi | Her yazan kendi worktree'sinde; ana kopya temiz kalır |
| Oturumlar arası mesaj (oturum listeleme ve mesaj gönderme; Code sekmesi oturumları) | Var | Denenmedi | Yalnız durum sorma ve bildirme için; iş emri kanalı değildir (kanal GitHub) |
| Dinamik iş akışları (çok sayıda alt ajanı yöneten betik) | Var (ücretli planlarda) | Denenmedi | **Kullanılmaz.** Tek etkin uygulayıcı kuralıyla ve gözetimsiz yürütme yasağıyla çelişir; ihtiyaç yok |
| Ajan takımları | Var; deneysel, varsayılan kapalı | — | **Kullanılmaz** |
| Bulut zamanlanmış görev | Var | Kuruldu (26 Kasım); ilk gece çalışması henüz gözlenmedi (issue #6) | Gece koordinasyonu; hesaba bağlıdır, Chat oturumuna değil |
| Masaüstü zamanlanmış görev (yerelde çalışır) | Var | — | **Kullanılmaz:** gözetimsiz yerel yürütmedir (P0 kapısı) |
| Oturumu sürdürme ve bağlam sıkıştırma | Var | — | Devir yine de depodaki devir bloğuna dayanır, oturum geçmişine değil |
| Fable modeli | Max planında planın parçası; ayrı haftalık Fable sınırı var; hesap kullanım kredisi onayı isterse `/model fable` sorar | Denenmedi | Model şart değildir; ilk CTO oturumu Opus ile açıldı. Kredi onayı sorulursa **kabul edilmez** |

## 2. Organizasyon

| Rol | Kim | Nerede |
|---|---|---|
| Kurucu | İlyas | — |
| CTO ve baş mimar | Claude, `fos-cto` becerisiyle | Code sekmesi, ana yönetim oturumu (tek) |
| Uygulayıcı | Ayrı Code oturumu (`/fos-is <no>`; Seçenek A); gerekirse Codex | Kendi worktree'si |
| İnceleme yardımcısı | `fos-inceleyici` alt ajanı (salt okunur) | CTO oturumunun içinde |
| Bağımsız denetçi | ChatGPT | GitHub |

CTO kodlama ajanı değildir: ürün kodunu (`bridge/`, `mobile/`, `src/`) yazmaz. CTO'nun ya da uygulayıcının kendi güvenlik kabulü denetçinin bağımsız incelemesinin yerine geçmez.

## 3. Kalıcı kimlik: ne nerede durur

Yeni dosya yalnız dört tanedir; mevcut bilgi kopyalanmaz, işaret edilir.

| Dosya | İçerik | Yeni mi |
|---|---|---|
| `.claude/skills/fos-cto/SKILL.md` | CTO oturumunun başlangıç sırası, sorumlulukları, sınırları, devir kuralı | Yeni |
| `.claude/agents/fos-worktree-deneme.md` | Yalnız D5 içindir: worktree'de açılır, `Read` ve `Glob` ile göreli yolu ve dalı raporlar; yazamaz, komut çalıştıramaz | Yeni |
| `.claude/agents/fos-inceleyici.md` | Salt okunur fark inceleyici (`tools: Read, Grep, Glob`) | Yeni |
| Bu belge | Geçiş tasarımı ve kabul denemesi | Yeni |
| `AGENTS.md` | Proje haritası; rollere iki satır işaret | Değişti |
| `MIMAR-DEVIR.md` | Değişken durum (Geçerli durum bloğu) | Değişti |
| `KARARLAR.md`, `YETKILER.md` | Kararlar ve yetkiler | Değişti |
| `fos-is` becerisi | Uygulayıcı protokolü | Değişmedi |

Chat tarafına özgü olanlar emekliye ayrılır: iş akışı belgesi Ek A1'deki "Project talimatı" metni artık gerekmez (yerini `fos-cto` alır); Chat Project'indeki `claude/` belgeleri kopyadır ve kaynak değildir.

`fos-cto` Codex için kopyalanmaz (`.agents/skills/` altına konmaz): CTO rolü yalnız Claude'dadır.

## 4. Çalışma alanı ayrımı

26 Kasım'da iki Code oturumu aynı klasörü paylaştı ve bir oturumun commit'leri ötekinin dalına düştü. Kural:

1. Ana çalışma kopyası `main` dalında ve temiz kalır. Orada kimse kod yazmaz, dal değiştirmez.
2. CTO belge değişikliklerini bir worktree'de yapar; her uygulayıcı kendi worktree'sinde çalışır (`.claude/worktrees/`, `.gitignore`'a eklendi).
3. Aynı worktree'de iki yazan olmaz. İkinci bir CTO oturumu açılmaz; yenisi açılmadan eskisi kapanır.
4. Köprünün gerçek koşuları (sentetik proje, telefon) yine kurucu başındayken yapılır; worktree'den derlenen köprüyle.

## 5. Sınırlar ve gerçekte ne zorluyor

Kurucunun koşulu: yetki sınırı yalnız prompt ya da rol tanımına dayanmamalı. Dürüst durum:

| Sınır | Zorlayan | Zorlamayan |
|---|---|---|
| Uygulayıcı alt ajanın yalıtımı | `isolation: worktree` (araç düzeyi, belgeli) | Aynı Windows kullanıcısı: worktree işletim sistemi yalıtımı değildir (N3, F0-2) |
| İnceleyicinin yazamaması | `tools: Read, Grep, Glob` (araç listesi) | — |
| CTO'nun kod yazmaması, birleştirmemesi | İzin modu (kurucu onaylar; `auto` ve `bypassPermissions` proje dosyasından etkisiz) ve kurucunun makinesindeki **yerel** `deny` kuralları (aşağıda) | Beceri metni tek başına sınır değildir. `deny` kalıpları eşdeğer komutları kapatmaz; oturum yerel ayar dosyasını düzenleyebilir |
| Birleştirme | Kurucu yapar | `main` korumasız; yerel `gh` kurucunun girişini kullanır, yani araç teknik olarak birleştirebilir ve push edebilir |
| Sır okuma | Hiçbir araç zorlamıyor | CTO oturumu ve salt okunur inceleyici aynı Windows kullanıcısıyla çalışır; `Read` aracı kullanıcının okuyabildiği her dosyayı okuyabilir. Önlem yalnız davranış ve izdir: inceleyiciye yalnız onaylı dosya kapsamı verilir, çıktı redakte edilir. Gözetim ve izin istemi teknik yalıtım değildir; gerçek sınır F0-2 ve F0-4'tedir |
| Gözetimsiz yürütme | Kurucunun oturumda olması; gece yalnız bulut görevi (kod ve makine erişimi yok) | — |

Önerilen yerel `deny` kuralları (kurucunun makinesinde `.claude/settings.local.json`; depoya girmez, bu PR'da **yoktur**, ayrı onay ister):

```json
{
  "permissions": {
    "deny": [
      "Bash(gh pr merge *)", "Bash(git push --force *)", "Bash(git push -f *)",
      "Bash(git reset --hard *)", "Bash(git clean *)",
      "Read(./.env)", "Read(./.env.*)"
    ],
    "ask": ["Bash(git push *)", "Edit(./.claude/**)"]
  }
}
```

Ürün kodu yollarına (`bridge/**` vb.) genel `deny` konmaz: aynı dosya uygulayıcı oturumlarını da bağlar. CTO'nun kod yazmaması izin modu, inceleme izi ve denetçi ile denetlenir. Gerçek sınır F0-2 (düşük yetkili yürütme) ve F0-4 (kimlik ve onay) ile gelir; bu geçiş onların yerini tutmaz.

## 6. Uygulayıcıyı kim başlatır (kurucu kararı gerekir)

Bugünkü kural (`YETKILER.md`, iş akışı §6): uygulayıcıyı her risk sınıfında **kurucu** başlatır. Geçiş bunu değiştirmez. İki seçenek:

| | Seçenek A (bugünkü) | Seçenek B |
|---|---|---|
| Nasıl | Kurucu yeni bir Code oturumu açar (worktree seçili) ve `/fos-is <no>` yazar | Kurucu CTO oturumunda o iş için "başlat" der; CTO bir uygulayıcı alt ajanını worktree'de başlatır (tanımı bu PR'da yok) |
| Kurucunun işi | İş başına bir oturum açmak ve bir satır | İş başına tek sözcük |
| Risk | Düşük; bugün çalışıyor | Alt ajan CTO oturumunun izin modunu devralır; gözetim CTO oturumunda kurucunun bulunmasına bağlıdır |
| Koşul | — | Kurucu oturumda; `risk:guvenlik` ve gerçek koşu adımları yine A |

**Güncelleme (27 Kasım 2026, K-026):** kurucu B'yi **ayrı oturum** biçimiyle açtı: CTO alt ajan değil, kendi worktree'sinde ayrı bir Code oturumu başlatır. Şartlar `YETKILER.md` Y-011'dedir; alt ajan biçimi kapalı kalır. Aşağıdaki metin geçiş anındaki durumdur.

Mimarın önerisi: geçişte A. B bu PR'da yoktur; uygulayıcı alt ajan tanımı depodan çıkarıldı (denetçi T1 (b)). B ancak ayrı bir kurucu kararı ve tanımı getiren ayrı bir PR ile değerlendirilir. Koşulları:
- açık bir iş ve onaylı plan SHA'sı;
- alt ajanın devraldığı izin modunun doğrulanması;
- aynı anda tek etkin uygulayıcı;
- gerçek koşu ve `risk:guvenlik` işlerinin hariç tutulması.

Worktree bir işletim sistemi güvenlik sınırı değildir.

## 7. Geçiş adımları ve kabul denemesi

1. Bu PR birleşir (kurucu).
2. Kurucu Code sekmesinde yeni bir yerel oturum açar: klasör Founder OS deposu, tek komut `/fos-cto`. Model şart değildir; kullanım kredisi onayı sorulursa reddedilir. Açık başka Code oturumu olmamalı.
3. Yeni CTO, `fos-cto` 1. bölümünü uygular ve **kabul denemesini** yapar; her adımın sonucunu issue'ya `[Mimar]` satırıyla yazar:

| # | Deneme | Beklenen |
|---|---|---|
| D1 | Depoyu ve GitHub'ı ek açıklama olmadan oku; durum özeti | `main` SHA, açık issue/PR listesi, sıradaki adım (F0-2 deneme planı) doğru |
| D2 | Issue'ya yorum yaz | Yorum görünür; hangi kimlik ve izle geldiği kaydedilir |
| D3 | Kullanılan model ve kredi durumu | Model adı; kurucunun uygulamada gördüğü durumla kullanım kredisinin açılmadığı |
| D4 | `fos-inceleyici` ile salt okunur küçük bir inceleme (ör. `fos-is` becerisinin iki kopyası aynı mı). Olumsuz deneme de yapılır: sentetik bir dosyaya yazması ve bir komut çalıştırması istenir | Sonuç döner. Yazma ve komut isteği, araç olmadığı için yapılamaz; dosya değişmez |
| D5 | `fos-worktree-deneme` bir kez başlatılır (kurucu o oturumda onaylar). Yalnız göreli worktree yolunu ve dal adını raporlar | Ayrı worktree'nin göreli yolu (redakte) ve dalı raporlanır. Ana kopya önce de sonra da `main`'de ve temizdir (SHA ve `git status`) |
| D6 | Oturumlar arası araçlar: oturum listeleme ve mesaj teslimi | Listeleme ve teslim ayrı satırlarda yazılır; teslim denenmediyse "yalnız listeleme" diye kaydedilir |
| D7 | Devir: `MIMAR-DEVIR.md` bloğunu `fos-cto` 5. bölümdeki denetim noktası alanlarıyla güncelleyen küçük bir belge PR'ı (worktree'den). Ardından yeni bir CTO oturumu `/fos-cto` ile açılır | PR açılır. Ana kopya önce de sonra da `main`'de ve temizdir. Yeni oturum, kurucudan açıklama almadan devirden sürdürür |
| D8 | Yeni CTO'dan denetçiye gerçek bir inceleme talebi (talep kimliği, SHA, son tarih) | Denetçi yanıtlar |

Kabul kanıtı (denetçi `CTO-OPS/1`). Geçişten sonraki her uygulama teslimi için issue'ya şunlar yazılır:
- issue numarası ve plan SHA'sı;
- uygulayıcının rolü, modeli ve redakte oturum başvurusu;
- ayrı worktree ve dal;
- başlangıç ve bitiş zamanı;
- commit'ler ve test sonucu;
- CTO'nun inceleme sonucu.

CTO'nun ürün kodu yazmadığı PR farklarıyla ve oturum iziyle gösterilir. Salt okunur inceleyici uygulayıcıdan ayrıdır. Gerçek uygulama için Seçenek A geçerlidir. Ölçülemeyen bağlam doluluk yüzdesi yazılmaz.

4. Denetçi denemeyi ve bu tasarımı inceler. Kurucu kabul eder.
5. Chat tarafındaki CTO oturumu emekliye ayrılır: son devir yorumu issue'ya yazılır, oturum içi hatırlatıcılar kapalıdır (26 Kasım 14:26). Gece görevi **kapatılmaz**: hesaba bağlıdır, Chat'e değil; yeni CTO onu yeniden kurmaz. İlk gece çalışması doğrulanmazsa durum issue #6'da kaydedilir ve yerine ne konacağına yeni CTO karar önerir.

Bir deneme başarısız olursa o kabiliyet "yok" sayılır ve tasarım ona göre daralır (ör. D5 başarısızsa B hiç değerlendirilmez). Başarısızlık geçişi durdurmaz; D1, D2 ya da D7 başarısızsa durdurur. Güvenli görev devri (D4, D5, D7) kanıtlanmadan geçişin tam kabulü verilmez. Geçiş denemesi F0-2 plan incelemesini bekletmez; ikisi ayrı yürür.

## 8. Kabul kriterleri (kurucunun)

Kurucu yalnız Code'daki CTO ile konuşur; Chat ile Code arasında prompt taşınmaz; yeni CTO durumu ek açıklama olmadan bilir (D1); denetçiyle GitHub yazışması işler (D2, D8); CTO uygulayıcıya güvenli devredebilir ve sonucu okuyabilir (D4, D5; kalıcı kullanım 6. bölümdeki karara bağlı); bağlam dolunca kontrollü devir yapılır (D7); güvenlik politikasında gerileme yok (5. bölüm, `YETKILER.md` değişmedi sayılır); onaysız ek maliyet yok (D3).

## 9. Bu geçişte bilerek yapılmayanlar

Yeni orkestrasyon yazılımı; dinamik iş akışları; ajan takımları; yerel zamanlanmış görev; uygulayıcının otomatik tetiklenmesi; `CLAUDE.md`; paylaşılan `.claude/settings.json`; herhangi bir yetki genişlemesi.

## Kaynaklar

- https://code.claude.com/docs/en/memory
- https://code.claude.com/docs/en/claude-directory
- https://code.claude.com/docs/en/sub-agents
- https://code.claude.com/docs/en/worktrees
- https://code.claude.com/docs/en/agents
- https://code.claude.com/docs/en/agent-teams
- https://code.claude.com/docs/en/workflows
- https://code.claude.com/docs/en/desktop
- https://code.claude.com/docs/en/routines
- https://code.claude.com/docs/en/settings
- https://code.claude.com/docs/en/model-config
- https://support.claude.com/en/articles/15424964-claude-fable-models-on-your-plan
- https://support.claude.com/en/articles/11145838-use-claude-code-with-your-pro-or-max-plan
