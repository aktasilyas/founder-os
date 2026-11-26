# Mimar devir notu

Yeni bir mimar oturumu (sohbet tarafındaki Claude) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 26 Kasım 2026, 10:40 (UTC+3). Yazan: mimar.
- **main:** `4024ebe` (K5 bitti). Bu not yazılırken PR #1 ve koordinasyon PR'ı açıktı; ikisini de kurucu birleştirir. Sıra: önce PR #1, sonra koordinasyon PR'ı, ikisi de "merge commit" ile (squash değil; ikinci PR birincinin üstüne kuruludur).
- **Açık PR ve dallar:** PR #1 `docs/2026-11-26-revizyon-ve-is-akisi` (onaylanan uç `728b6d5`); koordinasyon PR'ı `docs/2026-11-26-koordinasyon-altyapisi`. F0-1 dalı `f0-1/kopru-sertlestirme` Code başlayınca açılır.
- **Etkin iş:** issue #2 `[F0-1] Köprü sertleştirme`, `durum:onayli`, `risk:guvenlik`. Plan r3, blob `b1a39f4`. Uygulayan: Claude Code; kurucu `/fos-is 2` ile başlatır (iki PR birleştikten sonra). Henüz başlamadı.
- **Bekleyen inceleme:** yok. PR #1 altında iki tur tamamlandı (yorumlar 7181841492, 7182723435; yanıtlar 7182267388, 7183426557), açık anlaşmazlık ve ESCALATE yok. Denetçi F0-1 PR'ını açılınca inceler; `risk:guvenlik` olduğu için birleştirmeden önce denetçi ACCEPT gerekir.
- **Geçerli yetkiler:** `YETKILER.md` Y-002…Y-006. Gece izni (Y-001) 10:00'da bitti.
- **Kararlar:** `KARARLAR.md` K-001…K-009.
- **Bekleyen kurucu kararları:** PR #1 ve koordinasyon PR'ını birleştirmek; iş akışı Ek A1 metnini Project talimatına yapıştırmak; K5 kabulü ve A44 ("Alışveriş Listesi" kapıda bekliyor, aktif proje sınırında 1 yer tutuyor).
- **Otomasyon:** mimar oturumunda kurulu uyandırma yok (önceki oturumunkiler devralınmadı). ChatGPT tarafında saatlik GitHub takibi var (kurucunun beyanı).
- **Açık riskler:** N1 açık (ajan kendi birleştirme kapısını onaylayabilir; F0-2 ve F0-4 geçene dek kapanmaz). Gözetimsiz yürütme kapalı: kapı F0-1…F0-6'nın bütün P0 kabul testleri. `main` korumasız, GitHub onayı sözleşme düzeyinde.
- **Yeni oturumun ilk görevi:** issue #2 ve PR'ının durumunu oku. Code başladıysa raporu, commit'leri ve test sonuçlarını incele, bulguları issue'ya yaz. Başlamadıysa iki PR'ın birleşip birleşmediğine bak.
- **Yapılmayanlar:** kalan diyagramlar (karar belgesi 14. bölüm), F0-2 deneme planı, K5b revizyonu (F0-4 ile birlikte), A3 ayar taslağı (ayrı onay).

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
