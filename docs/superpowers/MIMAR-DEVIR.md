# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 27 Kasım 2026, ~23:10 (UTC+3). Yazan: CTO (Code oturumu, `/fos-cto`).
- **origin/main:** `db2c3b1` (PR #29: K-024, Y-010). PR #29, K-025 commit'i (`cd2dda4`) push edilmeden 13 sn önce birleşti; K-025 bu PR'la `main`'e girer (cherry-pick).
- **Yön (K-024):** ürün hızı öncelikli; sprint işlerinde görev başına kurucu kararı, yetki kaydı ve denetçi turu yok. Sprintten sonra altyapı yalnız sağlamlığın gerektirdiği kadar.
- **SPRINT-1 (#28; 28 Kasım – 4 Aralık):** hedef K5 şirket sürecinin telefondan uçtan uca kullanılması.
  - S1 #30 (Claude Code, `mobile/`): K5 sözleşmesi, ilerleme çubuğu, D12, D13. Plan `plans/2026-11-27-sprint-1-s1-k5-mobil.md`.
  - S3 #31 (Codex): #8 madde 6 (iki rapor) ve madde 3 (regresyon testi; bugünkü kodda kapalı görünüyor), A38 madde 5 ve 6 (`projects_screen.dart`, `doc_summary.dart`). Plan `plans/2026-11-27-sprint-1-s3-bakim.md`. #24'ün işini kapsar.
  - Daralma: #8 madde 4 `GitCliClient.cs` ister, sınıf dışı; #8'de kalır (2 ve 5 ile). A38 madde 1–4 S4'e (S1 birleşince).
  - S2 (Claude Code): D14–D15 not sayfası, kapılarda "Düzelt", D17 harcama. S4 (Codex): A38 madde 1–4. İkisi de S1 birleşince yazılır.
  - S5: kurucunun telefonda kabul koşusu (gün 7).
- **Akış:** plan PR'ı birleşince mimar #30 ve #31'e onay bağını yazar (plan blob, birleşme commit'i, taban) ve `durum:onayli` yapar. Sonra kurucu: `/fos-is 30` (yeni Code oturumu, worktree) ve Codex'te S3. Codex için yeni bağımsız klonu mimar hazırlar (uzak `origin`, ayrık HEAD).
- **İnceleme:** sınıf içi PR'larda tek inceleme mimarındır; testleri kabulden önce mimar da koşar (CI yok). Golden çakışmasında ikinci birleşen dal `main`'i merge commit ile alır ve yeniden üretir.
- **Denetçi:** `SPRINT-1/YETKI-T1` (PR #29 altında) yanıtsız; son tarih 28 Kasım 12:00. PR birleşti; düzeltme maddesi gelirse sprint içinde ayrı belge PR'ı.
- **Ertelenen:** F0-2b (#16; 4 Aralık'ta yeniden karar; açık bulgular #16 yorum 7225273323). F0-3, F0-4, K6. Kayıt dalları: `docs/2026-11-27-f0-2b-1-plan` (`76fdf97`), `docs/2026-11-27-koord-2-p4-plan` (`82085de`).
- **Köprü kuralı (K-024 şart 2):** yalnız kurucu başındayken, yalnız sentetik projelerle; araştırma gerçek fikirle koşulmaz. N1, B2, B4 açık.
- **Worktree'ler:** `fos-is-7-daaaac`, `fos-is-7-da2367` (bitmiş #7), `sprint1` (önceki CTO, dal `docs/2026-11-27-sprint-1`, işi bu PR'a taşındı) ve bu PR'ın `cto-sprint-1-paketler`'i. Ana kopya `main`'de ve temiz. Çalışan süreç yok.
- **Son test:** `dotnet test` 822/822 (`939ba49`; ürün kodu o günden beri değişmedi). Mobil testler bu oturumda koşulmadı.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-010. Seçenek A; B yok.
- **Bekleyen kurucu işleri:**
  - Bu PR'ın birleşmesi (merge commit; `KARARLAR.md` değiştiği için Y-008 dışı).
  - Telefonda K4 uygulamasının yeni köprüyle açıldığına bakmak (A43) ve A44 kararı.
  - Codex'te onaylayıcıyı kullanıcıya çevirmek; `main` için dal koruması (plan izin veriyorsa).
  - Makinede işveren verisi olup olmadığının doğrulanması (K-024 şart 2).
  - Eski worktree'lerin ve `founder-os-codex-p1` klonunun silinmesi (kurucunun kararı).
- **Açık riskler:** N1, B2, B4. `main` korumasız. Kurucunun `gh` girişi geniş; Codex de onu kullanır. CI yok.
- **Ders (bugün):** birleştirmeden önce PR ucunu denetle; uç değiştiyse PR yorumu yetmez, kurucuya söyle.
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra: bu PR birleştiyse #30 ve #31'in onay bağı ve `durum:onayli`; Codex klonu ve başlatma satırı; 28 Kasım K-016 ölçümü (#10, denetçinin `DEVIR/27K` notlarıyla).

## Rol

Founder OS'un CTO'su ve baş mimarısın. Rolün tanımı, sorumlulukların ve sınırların tek yerde durur: `.claude/skills/fos-cto/SKILL.md`. Bu dosya yalnız değişken durumu ve depoya özgü pratik notları taşır.

## Çalışma döngüsü

Protokol: `docs/superpowers/specs/2026-11-26-ai-ekip-is-akisi-design.md`.

1. Plan `docs/superpowers/plans/` altına yazılır ve bir issue açılır (şablon: `.github/ISSUE_TEMPLATE/is.md`). Bağımsız inceleme issue ya da PR altında, en çok iki tur.
2. Kurucu onaylar; karar `KARARLAR.md`, yetki `YETKILER.md` içine kaynağıyla yazılır; issue `durum:onayli` olur ve onay bağı (plan blob SHA, commit, taban SHA, kapsam) gövdeye yazılır.
3. Kurucu Code'a `/fos-is <no>` yazar. Code işin dalında uygular, her görevden sonra raporu günceller, push eder ve issue'ya tek satır yazar.
4. Mimar issue, rapor (`docs/superpowers/reports/<plan>-rapor.md`), commit ve PR farkını inceler; bulguyu issue'ya yazar; Code oturumunun sürmesine, sıkıştırılmasına ya da yenilenmesine karar verir. Kalıcı açık konular `ACIK-KONULAR.md` içine; bu dosyayı yalnız mimar değiştirir.
5. PR'ı kurucu birleştirir.

## Repo ve git

- `aktasilyas/founder-os`. `main`'e doğrudan push yok; her iş bir dal ve PR. Commit: `git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit`; push: `git -c push.negotiate=true push -u origin <dal>`. Commit mesajının sonunda oturumun verdiği atıf satırları.
- Oturumda GitHub GraphQL kapalı; issue, etiket ve PR işlemleri `gh api repos/aktasilyas/founder-os/...` (REST) ile yapılır.
- Depo erişimi her oturumda denenir (`add_repo`); yazma erişimi kurucunun o oturumdaki sözüne bağlıdır. Depo, masaüstü uygulamasında klasör bağlanınca kurucunun bilgisayarından da okunabilir; o yoldan commit atılmaz.
- Web uygulaması (Next.js, `src/`) donduruldu (24 Kasım); kuralları Dart taşımasının referansı. Flutter: `docs/flutter/KAPSAM.md`, `KURALLAR.md`, `TASARIM.md`; kod `mobile/`. Köprü: `bridge/`, kuralları `bridge/AGENTS.md`.

## Figma

Dosya "Founder OS — Mobil", fileKey `mKBkVjVj1L3Snc8WACw0YW`, sayfa `Mobil v1`. Renk değişkenleri koleksiyonu `Renk`. Çerçeveler: A1 3:82, A2 5:64, A3 9:236, A4 5:239, A5 9:309, A6 9:377, A7 5:158, A8 12:224, A9 12:424, A10 12:481; B1 13:250, B2 13:315, B3 13:427, B4 13:496, B5 15:445, B6 14:315, B7 14:451, B8 14:504; C1 14:546, C2 15:529, C3 14:612; Bileşenler 3:24, Temeller 15:612. İlyas'ın koltuğu Collab olduğu için bağlantı ayda 20 çağrıyla sınırlı (A17); çerçevelerin PNG'leri `docs/flutter/ekranlar/` altında, önce onlara bak. Örnek metinlerde "fi" arasına U+200C konur (yalnız Figma'da).
