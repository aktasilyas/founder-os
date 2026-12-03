# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Anlık görüntü:** `main@e5eca18`, 3 Aralık 2026 ~18:30 (UTC+3). Yazan: Claude CTO (`/fos-cto`, kurucunun iletisiyle başlayan tur). Bu bir anlık görüntüdür. Yeni oturum canlı `main`'i, #6'yı ve issue'ları okur.
- **Ana kopya:** `main`'de, `e5eca18`. İzlenmeyen dört klasör var: `.agents/skills/fos-cto/`, `.codex/`, `reports/`, `research_notes/` (CTO oturumları açmadı; dokunulmadı).
- **Kimlik değişti (GP-05 aşama 2, #278):**
  - Yerel `gh` ve `git push` artık makine hesabıyla (`aktasilyas-ajan`) çalışır: klasik belirteç, kapsamlar `repo`, `read:org`, `gist`; **`workflow` yok**; depo yetkisi yazma, yönetici değil. Döndürme tarihi 3 Mart 2027.
  - Yerel oturum `.github/workflows/**` itemez; iş akışı dosyasını bulut oturumu iter (ölçüldü: itebiliyor).
  - CTO, denetçi ve uygulayıcı yorumları aynı hesaptan görünür; rol satırı kimlik kanıtı değildir. Kurucunun yorumu yalnız `aktasilyas` hesabından gelendir.
  - Makine belirteci kural kümesinin atlama listesini, ortam ayarını ve özel uygulamayı okuyamaz; bunlar kurucu beyanıyla kaydedilir.
  - B7: yerel ajan oturumu açıkken bu makinede kurucu GitHub web oturumu kapalıdır; onay ve birleştirme telefondan.
- **`main` koruması (kural kümesi `main-baslangic`, etkin; atlama listesi boş):** PR zorunlu; 1 onay, kod sahibi incelemesi, yeni itmede bayat onay düşer, son itmeyi iten onaylayamaz; altı `ci` denetimi zorunlu (kaynak GitHub Actions) ve "dal güncel olmalı" açık; silme ve zorla itme kapalı. `is-dallari` etkin (zorla itme kapalı). `dur-kilit` kapalı bekler (DUR-2; ölçülmedi). Otomatik birleştirme kapalı.
  - **Sonucu:** GP-06'ya dek her birleşme kurucunun onayını ister; Y-031 ve Y-032 yollarında CTO ve denetçi tek başına birleştiremez. Kurucunun yazdığı PR'ı kurucu onaylayamaz; makine hesabından yeniden açılır.
- **Organizasyon:** yürürlükte K-047/Y-028, K-048/Y-029, K-049/Y-030, K-050/Y-031, K-051/Y-032, K-052/Y-033 (Kapılı Hat geçişi). Pilot ölçümü 13 Aralık. #6'da dur kaydı görülmedi; her adımdan önce yeniden bakılır. MOCK-FIRST (#6 yorum 7307181029) geçerli.
- **GP paketleri:**
  - Bitti ve `main`'de: GP-00, GP-02, GP-03, GP-04 (#265, PR #275), GP-04a (#266, PR #268), GP-04b (#276, PR #277), GP-05b (#280, PR #282, `e5eca18`).
  - GP-01 #267: B6 ve C4–C5, #278 aşama 2–3 kayıtlarıyla yapıldı; issue açık.
  - **GP-05 #278 (kurucu yönergesi; açık):** aşama 1–3 kayıtlı. 2.5 yazma yolu sınamasının yerel ayağı tuttu; **negatif 1'in bulut tekrarı bekliyor** (kurucunun başlattığı bulut oturumundan `main`'e boş commit itmesi reddedilmeli). 5.2 koruması öne alındı (yukarıdaki kural kümesi). **Aşama 5 (zorunlu `kapi`) yapılmadı.**
  - **GP-05b #280 (`durum:inceleme`, açık):** `kapi-hukum` açık. Gözlem 0, 1, 2, 4, 5 tuttu (yorum 7382921474); **gözlem 3 (yeşil `kapi` denetimi) henüz görülmedi.**
- **Kapı (`kapi`):** `main`'deki `kapi.yml`, her `ci` tamamlanışında ve elle (`pr=<no>`) koşar; hükmü `fos-kapi` (App ID 6031604) `kapi` adlı denetim olarak PR'ın HEAD'ine yazar. Anahtar yalnız `kapi` ortam sırrındadır (ortam dalı yalnız `main`); 3 Aralık'ta kurucu bir kez yeniledi. Kontrol issue'su #281: `DUR` etiketini kim koyarsa DUR-1 başlar, yalnız kurucu kaldırır. `kapi` henüz zorunlu denetim değildir; kırmızısı birleşmeyi kesmez.
- **CI (`ci.yml`):** altı iş: `ci-kopru`, `ci-kopru-windows`, `ci-mobil`, `ci-mobil-altin`, `ci-mobil-apk`, `sayim`. Taban (`.github/kapi/taban.json`): köprü Linux 1.245, köprü Windows 1.248, mobil 2.353, altın 47. Actions: yalnız GitHub'ın eylemleri, SHA sabitleme zorunlu, iş akışı izni salt okunur.
- **Son test:** `main@e5eca18` üzerinde `ci` koşusu 47130092660 altı işte yeşil. `kapi` 47132040467 (PR'sız, ikinci deneme) yeşil; 47136662835 (`pr=230`) #230'a `failure` yazdı (denetim 144361158444).
- **Açık PR'lar (yazarı kurucu; hepsi yeniden açılmayı ve taban güncellemesini bekler, GP-11):** #228 (F0-4a #221), #230 (YEDEK-T1 #201), #231 (C4 #222; platform kuyruğu), #234 (F0-6a #223), #99. Bu oturumda içerikleri incelenmedi; durumları 2 Aralık kaydından taşınır. MC-1b PR #240 birleşmiş.
- **Açık riskler:**
  - Aynı HEAD'e önce yeşil, sonra kırmızı yazılan `kapi` denetiminde GitHub'ın hangisini saydığı ölçülmedi (GP-06).
  - Makine hesabının kendi R3 PR'ını birleştirememesi canlı negatifle sınanmadı (GP-06).
  - `actions/create-github-app-token` `app-id` girdisini kullanımdan kalkmış sayıyor (`client-id`); değişimi R3 işidir (`bekci` KP11).
  - `fos-kapi`'de kullanılmayan bir client secret var (kurucu beyanı: değeri saklanmadı).
  - Altın işindeki geçici saat dilimi köprüsü (KT-2 #263); köprü test yarışı `JobWorkerFeatureLoopTests.cs:717` (kırmızı dönen koşu yeniden koşturulur, yeşil sayılmaz).
  - Yerel commit'lerin yazarı hâlâ kurucunun `user.name` değeridir; hiçbir kapı okumaz (GP-08'de yeniden bakılır).
- **Geçerli yetkiler:** kaynak her zaman `main`'deki `YETKILER.md`. Bu oturumda kullanılan: Y-033. Öteki kayıtlar oradan okunur; bu blok liste tutmaz.
- **Y-020:** açık gözetim penceresi yok; uygulayıcı başlatma, elle `kapi` tetiği ve `main`'e itme sınaması yalnız kurucunun iletisiyle başlayan turda.
- **Köprü kuralı (K-024 şart 2):** köprü yalnız kurucu başındayken ve sentetik projeyle çalışır. Gözetimsiz çalışma (yerel ve bulut) kapalı (Y-033 (5)).
- **Kapasite:** aktif yazan yok. GP-05b bulut oturumu (`claude/nifty-dirac-gheihx`) işini bitirdi; dalı birleşti. Çalışan süreç yok.
- **Worktree'ler:** ana kopya dahil 37 kayıt; birleşmiş işlere ait olanların temizliği GP-10 kapsamı. Bu PR'ın worktree'si `devir-gp05`.
- **`fos-cto` becerisi bayat:** 1. bölüm 4. adım "yerel `gh` kurucunun girişini kullanır" diyor; artık makine hesabıdır. Beceri R3 yoludur; düzeltmesi ayrı PR ve kurucu birleştirmesi ister.
- **Sıradaki:** (1) #280 gözlem 3: makine hesabının açtığı, güncel ve `ci`'ı yeşil bir PR'da `kapi` `success` görülür. (2) Negatif 1'in bulut tekrarı. (3) #278 aşama 5: kurucu `kapi`'yi zorunlu yapar (kaynak `fos-kapi`), altı `ci` denetimini kaldırır; CTO geri okur. (4) GP-06 canlı negatifleri. (5) GP-11: açık PR'ların makine hesabından yeniden açılması. (6) GP-08.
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

- `aktasilyas/founder-os`. `main`'e doğrudan push yok (kural kümesi reddeder); her iş bir dal ve PR. Yazan her oturum kendi worktree'sinde çalışır. Commit mesajının sonunda oturumun verdiği atıf satırları.
- Yerel `gh` makine hesabıyla (`aktasilyas-ajan`) girişlidir ve `git push` kimliği `gh` üzerinden alır. PR'ı makine hesabı açar; kurucu onaylar ve birleştirir.
- Web uygulaması (Next.js, `src/`) donduruldu (24 Kasım); kuralları Dart taşımasının referansı. Flutter: `docs/flutter/KAPSAM.md`, `KURALLAR.md`, `TASARIM.md`; kod `mobile/`. Köprü: `bridge/`, kuralları `bridge/AGENTS.md`.

## Figma

Dosya "Founder OS — Mobil", fileKey `mKBkVjVj1L3Snc8WACw0YW`, sayfa `Mobil v1`. Renk değişkenleri koleksiyonu `Renk`. Çerçeveler: A1 3:82, A2 5:64, A3 9:236, A4 5:239, A5 9:309, A6 9:377, A7 5:158, A8 12:224, A9 12:424, A10 12:481; B1 13:250, B2 13:315, B3 13:427, B4 13:496, B5 15:445, B6 14:315, B7 14:451, B8 14:504; C1 14:546, C2 15:529, C3 14:612; Bileşenler 3:24, Temeller 15:612. İlyas'ın koltuğu Collab olduğu için bağlantı ayda 20 çağrıyla sınırlı (A17); çerçevelerin PNG'leri `docs/flutter/ekranlar/` altında, önce onlara bak. Örnek metinlerde "fi" arasına U+200C konur (yalnız Figma'da).
