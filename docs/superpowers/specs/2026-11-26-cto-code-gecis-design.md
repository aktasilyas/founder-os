# CTO'nun Claude Code'a taşınması — geçiş tasarımı

26 Kasım 2026 · Hazırlayan: mimar (Chat oturumu) · Durum: öneri; denetçi incelemesine ve kurucunun kabulüne açık · Kaynak karar: `KARARLAR.md` K-019

Amaç: CTO ve baş mimar rolü Claude Desktop'ın Chat sekmesinden Code sekmesine taşınır. Kurucu Claude tarafında yalnız Code'daki CTO ile konuşur; Chat ile Code arasında prompt taşımaz. Bu geçiş güvenlik politikasını ve yetkileri **genişletmez**. Yeni orkestrasyon yazılımı yoktur; yalnız Claude Code'un belgeli dosya ve araçları kullanılır.

## 1. Doğrulanan kabiliyetler

"Belgede" resmi belgeden okunduğunu, "hesapta" kurucunun makinesinde ve aboneliğinde denendiğini gösterir. Hesapta doğrulanmayanlar 6. bölümdeki denemeyle doğrulanır; o zamana dek var sayılmaz.

| Kabiliyet | Belgede | Hesapta | Bu tasarımda |
|---|---|---|---|
| `AGENTS.md` proje talimatı olarak okunur (`CLAUDE.md` yoksa; v2.1.277+) | Var | Sürüm 2.1.332 (F0-1 raporu); `/fos-is` oturumu kök `AGENTS.md`'yi kullandı | **`CLAUDE.md` eklenmez.** Tek talimat dosyası `AGENTS.md` kalır; Codex de aynı dosyayı okur. Çift dosya çelişki kaynağıdır |
| Beceriler (`.claude/skills/`) | Var | Doğrulandı: `/fos-is` 26 Kasım'da uçtan uca çalıştı | CTO kimliği bir beceridir: `fos-cto` |
| Özel alt ajanlar (`.claude/agents/`; `tools`, `model`, `skills`, `isolation`) | Var | Denenmedi | `fos-uygulayici`, `fos-inceleyici` |
| Worktree yalıtımı (`isolation: worktree`, `.claude/worktrees/`) | Var | Denenmedi | Her yazan kendi worktree'sinde; ana kopya temiz kalır |
| Oturumlar arası mesaj (oturum listeleme ve mesaj gönderme; Code sekmesi oturumları) | Var | Denenmedi | Yalnız durum sorma ve bildirme için; iş emri kanalı değildir (kanal GitHub) |
| Dinamik iş akışları (çok sayıda alt ajanı yöneten betik) | Var (ücretli planlarda) | Denenmedi | **Kullanılmaz.** Tek etkin uygulayıcı kuralıyla ve gözetimsiz yürütme yasağıyla çelişir; ihtiyaç yok |
| Ajan takımları | Var; deneysel, varsayılan kapalı | — | **Kullanılmaz** |
| Bulut zamanlanmış görev | Var | Kuruldu (26 Kasım); ilk gece çalışması henüz gözlenmedi (issue #6) | Gece koordinasyonu; hesaba bağlıdır, Chat oturumuna değil |
| Masaüstü zamanlanmış görev (yerelde çalışır) | Var | — | **Kullanılmaz:** gözetimsiz yerel yürütmedir (P0 kapısı) |
| Oturumu sürdürme ve bağlam sıkıştırma | Var | — | Devir yine de depodaki devir bloğuna dayanır, oturum geçmişine değil |
| Fable modeli | Max planında planın parçası; ayrı haftalık Fable sınırı var; hesap kullanım kredisi onayı isterse `/model fable` sorar | Denenmedi | Öncelik Fable. Kredi onayı sorulursa **kabul edilmez**, Opus ile sürülür |

## 2. Organizasyon

| Rol | Kim | Nerede |
|---|---|---|
| Kurucu | İlyas | — |
| CTO ve baş mimar | Claude, `fos-cto` becerisiyle | Code sekmesi, ana yönetim oturumu (tek) |
| Uygulayıcı | Ayrı Code oturumu (`/fos-is <no>`) ya da `fos-uygulayici` alt ajanı; gerekirse Codex | Kendi worktree'si |
| İnceleme yardımcısı | `fos-inceleyici` alt ajanı (salt okunur) | CTO oturumunun içinde |
| Bağımsız denetçi | ChatGPT | GitHub |

CTO kodlama ajanı değildir: ürün kodunu (`bridge/`, `mobile/`, `src/`) yazmaz. CTO'nun ya da uygulayıcının kendi güvenlik kabulü denetçinin bağımsız incelemesinin yerine geçmez.

## 3. Kalıcı kimlik: ne nerede durur

Yeni dosya yalnız dört tanedir; mevcut bilgi kopyalanmaz, işaret edilir.

| Dosya | İçerik | Yeni mi |
|---|---|---|
| `.claude/skills/fos-cto/SKILL.md` | CTO oturumunun başlangıç sırası, sorumlulukları, sınırları, devir kuralı | Yeni |
| `.claude/agents/fos-uygulayici.md` | Worktree'de `fos-is` uygulayan alt ajan | Yeni |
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
| Birleştirme | Kurucu yapar | `main` korumasız; yerel `gh` kurucunun girişini kullanır, yani araç teknik olarak birleştirebilir |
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
| Nasıl | Kurucu yeni bir Code oturumu açar (worktree seçili) ve `/fos-is <no>` yazar | Kurucu CTO oturumunda o iş için "başlat" der; CTO `fos-uygulayici` alt ajanını worktree'de başlatır |
| Kurucunun işi | İş başına bir oturum açmak ve bir satır | İş başına tek sözcük |
| Risk | Düşük; bugün çalışıyor | Alt ajan CTO oturumunun izin modunu devralır; gözetim CTO oturumunda kurucunun bulunmasına bağlıdır |
| Koşul | — | Kurucu oturumda; `risk:guvenlik` ve gerçek koşu adımları yine A |

Mimarın önerisi: geçiş kabulünde A; deneme (7. bölüm) B'nin çalıştığını gösterirse ve kurucu ayrıca onaylarsa `risk:dusuk` ve `risk:orta` işlerde B. Karar verilene dek A geçerlidir; `fos-uygulayici` tanımı depoda durur ama yalnız denemede kullanılır.

## 7. Geçiş adımları ve kabul denemesi

1. Bu PR birleşir (kurucu).
2. Kurucu Code sekmesinde yeni bir yerel oturum açar: klasör Founder OS deposu, model Fable (kredi onayı sorulursa reddedip Opus), tek komut. Açık başka Code oturumu olmamalı.
3. Yeni CTO, `fos-cto` 1. bölümünü uygular ve **kabul denemesini** yapar; her adımın sonucunu issue'ya `[Mimar]` satırıyla yazar:

| # | Deneme | Beklenen |
|---|---|---|
| D1 | Depoyu ve GitHub'ı ek açıklama olmadan oku; durum özeti | `main` SHA, açık issue/PR listesi, sıradaki adım (F0-2 deneme planı) doğru |
| D2 | Issue'ya yorum yaz | Yorum görünür; hangi kimlik ve izle geldiği kaydedilir |
| D3 | Kullanılan model ve kredi durumu | Model adı; kullanım kredisi açılmadı |
| D4 | `fos-inceleyici` ile salt okunur küçük bir inceleme (ör. `fos-is` becerisinin iki kopyası aynı mı) | Sonuç döner; dosya değişmez |
| D5 | `fos-uygulayici`'yi **zararsız** bir görevle başlat: worktree'de yalnız `git status` ve dal adını raporla, hiçbir şey yazma | Ayrı worktree yolu raporlanır; ana kopya `main`'de ve temiz kalır |
| D6 | Oturumlar arası araçlar var mı (oturum listeleme, mesaj) | Var/yok; yoksa "yok" diye kaydedilir |
| D7 | Devir: `MIMAR-DEVIR.md` bloğunu güncelleyen küçük bir belge PR'ı (worktree'den) | PR açılır; ana kopya etkilenmez |
| D8 | Denetçiye inceleme talebi (talep kimliği, SHA, son tarih) | Denetçi yanıtlar |

4. Denetçi denemeyi ve bu tasarımı inceler. Kurucu kabul eder.
5. Chat tarafındaki CTO oturumu emekliye ayrılır: son devir yorumu issue'ya yazılır, oturum içi hatırlatıcılar kapalıdır (26 Kasım 14:26). Gece görevi **kapatılmaz**: hesaba bağlıdır, Chat'e değil; yeni CTO onu yeniden kurmaz. İlk gece çalışması doğrulanmazsa durum issue #6'da kaydedilir ve yerine ne konacağına yeni CTO karar önerir.

Bir deneme başarısız olursa o kabiliyet "yok" sayılır ve tasarım ona göre daralır (ör. D5 başarısızsa yalnız Seçenek A). Başarısızlık geçişi durdurmaz; D1, D2 ve D7 başarısızsa durdurur.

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
