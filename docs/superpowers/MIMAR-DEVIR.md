# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Anlık görüntü:** `main@2b89220`, 1 Aralık 2026 ~21:10 (UTC+3). Yazan: Claude CTO (`/fos-cto`). Bu bir anlık görüntüdür. Yeni oturum canlı `main`'i, #6'yı ve issue'ları okur. Küçük değişiklikler #6'daki kuyruk kayıtlarıyla izlenir.
- **Ana kopya:** `main`'de. İzlenmeyen iki klasör var: `.agents/skills/fos-cto/` ve `.codex/` (bu oturum açmadı; dokunulmadı, kurucu ya da Codex CTO karar verir).
- **Organizasyon:**
  - Yürürlükte: K-047/Y-028, K-048/Y-029 ve K-049/Y-030 (pilot 13 Aralık'a dek). #6'da "Y-030 dur" kaydı yok; her Y-030 adımından önce yeniden bakılır.
  - MOCK-FIRST (#6 yorum 7307181029): mock gerçek entegrasyon, gerçek kanıt, ticari GO ya da P0 kabulü sayılmaz.
  - Denetçi yönü (#6 yorum 7319827390): mevcut sprint sürer; yeni strateji ya da izin turu yok. Sprint kapanışı 5 Aralık 18:00 (UTC+3).
- **Bugün birleşenler (öğleden sonra):**
  - B3 #192 (PR #200, `898c329`); AUTONOMY-READY programı (PR #206, `4558ee4`)
  - Planlar: #207 DUR-T1a, #210 A58, #211 F0-5a, #212 K7-T1, #216 DUR-T1b
  - DUR-T1a #203 (PR #213) ve DUR-T1b #215 (PR #218, `216fb5d`); K7-T1 #204 (PR #217, `7c76e78`)
  - A58-1 #209 (PR #214, `2b89220`; Linux 1245 geçti ve 3 atlandı, Windows 1248/1248)
  - #203, #204, #209, #215 `durum:bitti` ile kapandı.
- **Son test:** `main@7c76e78` mimar kopyasında biçim ve analiz temiz, `flutter test` 2389/2389. `2b89220` yalnız köprü tarafını değiştirdi; köprü 1248/1248 (PR ucunda, Windows).
- **Ürün ve telefon kuyruğu (Claude CTO):**
  - Plan PR #220, uç `8f7109b`, denetçide (kritik sınıf; Y-030 kapsamaz).
    - MC-1a #202 (blob `0b898f1`): denetçi ACCEPT. Yalnız ölçüm testi; ürün kodu değişmez. `risk:orta`.
    - YEDEK-T1 #201: denetçi CHALLENGE verdi; R1 yazıldı (blob `9ae967c`), yanıt PR #220 yorum 7320239232. İkinci tur ACCEPT'i bekleniyor.
    - İki ACCEPT aynı uçta gelince birleştirme Y-008 ya da kurucu. Sonra issue onay bağı ve `/fos-is`.
  - Karar kartı #219 (fikir GO kapısında ajan dosyası kanıtı): önerim A (bugünkü davranış sürsün). Kurucuda.
  - #6'ya not: telefon manifestinde `allowBackup` yazılı değil; varsayılanın veritabanını bulut yedeğine alıp almadığı doğrulanmadı.
- **Platform kuyruğu (Codex CTO):**
  - F0-5a #208 `durum:onayli`, hazır. Tek bekleyen: kurucunun Cloud ortamında Y-027 tetiği `/fos-is 208`.
  - Plan PR #224, uç `b9cea2d`, denetçide: F0-4a #221, C4 #222, F0-6a #223 (üçü TASLAK, yalnız sentetik).
  - C4 için tüketici ve ortak yol teyidimi #222'ye yazdım (yorum 7320261085).
  - F0-2b/A54 ve #99 BLOCKED.
- **Geçerli yetkiler:** Y-005, Y-006, Y-008, Y-011, Y-017, Y-018, Y-019, Y-020, Y-027, Y-028, Y-029, Y-030. Y-025 yürürlükte değil.
- **Y-020:** önceki grup kapandı. Açık gözetim penceresi yok; uygulayıcı başlatma ve birleştirme yalnız kurucunun iletisiyle başlayan turda.
- **Köprü kuralı (K-024 şart 2):** köprü yalnız kurucu başındayken ve sentetik projeyle çalışır. Gözetimsiz çalışma kapısı (F0-1…F0-6) kapalı.
- **Kapasite:** yazan en çok 2, bağlam en çok 6. Aktif yazan ve çalışan süreç yok.
- **Gerçek entegrasyon bağımlılıkları (açık):** Drift v5 APK cihazda denenmedi; GO kapısı yalnız sentetik veriyle sınandı; telefon ile köprü arasında canlı akış ölçülmedi.
- **Worktree'ler:**
  - Açık işe ait: `cto-plan-u3` (#220), `cto-devir-s2` (bu PR).
  - Birleşmiş işlere ait; yerel değişiklik denetimiyle kaldırılabilir: `190-beta-b2-3bd513`, `cto-dur-t1a`, `cto-dur-t1b`, `cto-k7-t1`, `cto-program`, `cto-review-200`, `cto-review-214`, `ecstatic-nash-88fe4a`, `heuristic-goldberg-b3f4b1`, `is-171-beta-b1-f6c4d8`, `strange-vaughan-cfcb07`, `unruffled-torvalds-a9f147`.
  - Dokunulmayanlar: `sprint1` (birleşmemiş commit) ve `pensive-bhabha-b9cbb9` (commit'siz deneme).
- **Sıradaki:** (1) #220'de denetçi sonucunu okumak; CHALLENGE sürerse ikinci ve son tur, sonra kurucuya tek kart; (2) birleşince #201 ve #202 onay bağı ve Y-011 ile başlatma (kurucu turunda); (3) #208 teslimi gelince kendi kopyamda test ve Y-030 (c) incelemesi; (4) ilk dört Y-030 tesliminin ölçümü ve sprint sonu raporu.
- **Yeni oturumun ilk görevi:** `/fos-cto`, ardından "Sıradaki".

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
