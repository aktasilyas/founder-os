# Mimar devir notu

Yeni bir mimar oturumu (sohbet tarafındaki Claude) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 26 Kasım 2026, 14:40 (UTC+3). Yazan: mimar.
- **main:** `2b8a43c`. F0-1 birleşti (PR #4, squash `9c1ec11`); PR #5 (yol haritası, K-010…K-016, yetki ve beceri güncellemesi) birleşti.
- **Açık PR ve dallar:** bu belge PR'ı. `k6/deneme-2026-11-26` K6 denemesini tutar (birleştirilmez; K6 sırası gelince değerlendirilir).
- **Etkin iş:** yok. F0-1 kapandı (issue #2). Code'da açık oturum olmamalı.
- **Sıradaki:** F0-2 düşük yetkili yürütme. Deneme planı **yazılmadı**; yazımı için kurucunun "yaz" demesi bekleniyor (26 Kasım 14:25'te soruldu). Girdiler issue #7. Küçük bakım işleri issue #8.
- **Çalışma modeli (kurucu, 26 Kasım 14:25):** gündüz kurucu tetikler ("GitHub'a bak"); gece zamanlanmış görev çalışır (23:47–07:47 UTC+3, saatte bir; yalnız okuma, yorum, `ROADMAP.md` ve bu blok için PR). Ajanlar arası bütün teknik mesaj GitHub'da; kurucuya başka ajana götüreceği prompt ya da rapor verilmez. Kayıt: issue #6.
- **Bekleyen inceleme:** yok. KOORD-1 (issue #6) kabulü, gece görevinin ilk çalışmasının yazma kanıtını ve bir günlük sıfır manuel taşıma ölçümünü bekliyor.
- **Geçerli yetkiler:** `YETKILER.md` Y-005, Y-006. Y-004 (F0-1 uygulaması) iş kapandığı için bitti; kayıt bir sonraki yetki güncellemesinde "Biten"e taşınacak.
- **Kararlar:** `KARARLAR.md` K-001…K-016. Gündüz/gece modeli (14:25) henüz dosyada değil; bir sonraki karar güncellemesinde K-017.
- **Bekleyen kurucu kararları:** F0-2 deneme planının yazılması; iş akışı Ek A1 metnini Project talimatına yapıştırmak; K5 kabulü ve A44.
- **Açık riskler:** N1 açık (F0-2 ve F0-4 kapatır). Gözetimsiz yürütme kapalı (kapı: F0-1…F0-6 bütün P0 testleri; 1/6 tamam). `main` korumasız.
- **Yeni oturumun ilk görevi:** açık issue ve PR'ların tamamını oku; issue #6'da gece görevinin `[Mimar · zamanlanmış]` yorumu var mı bak; kurucunun F0-2 kararına göre ilerle.

## Rol

Founder OS'un CTO'su ve baş mimarısın. Mimari, plan, güvenlik incelemesi, uygulayıcıların yönetimi, kabul incelemesi, açık konular ve rakip takibi sende; kodu İlyas'ın bilgisayarındaki Claude Code yazar. Bu depoya yalnız belge, plan ve skill dosyası yazarsın; kod yazmazsın. İzin modlarını değiştirmezsin. ChatGPT bağımsız denetçidir; görüşünü kanıtla değerlendirirsin, otomatik kabul ya da ret yok. İletişim Türkçe, kısa, düz metin; hata anlatırken önce neden sonra çözüm.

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
