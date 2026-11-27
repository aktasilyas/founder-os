# Mimar devir notu

Yeni bir CTO oturumu (Code sekmesinde, `/fos-cto` ile) buradan başlar. En üstteki "Geçerli durum" bloğu her devirde **yeniden yazılır** (en çok 40 satır); eski durum bölümleri git geçmişindedir (son uzun sürüm: commit `728b6d5`). Açık PR ve dallardaki daha yeni sürüme de bak.

## Geçerli durum

- **Sürüm:** 26 Kasım 2026, 23:50 (UTC+3; sistem saati). Yazan: CTO (ikinci Code oturumu, 19:10); denetçi yanıtlarından sonra zamanlanmış koordinasyon çalışması güncelledi. Bu PR, PR #14'ün üstüne kuruludur.
- **origin/main:** `843cd67`. Güvenlik temeli 1/6 (F0-1).
- **Açık PR ve dallar:**
  - #14 `docs/2026-11-26-d7-devir` (`810de12`): D7 devri ve Y-008. Denetçi `GECIS-1/D7` ACCEPT (yorum 7201329989, belge kabulü); hariç dosyalara dokunduğu için kurucu birleştirir.
  - Bu PR: #14'ten sonra, merge commit ile birleşir.
  - #15 `is/7-f0-2-deneme` (`2bd3d7a`, taslak): F0-2 denemesi; Görev 1–3 bitti.
  - `k6/deneme-2026-11-26` (birleştirilmez). Yerel `f0-1/kopru-sertlestirme` `2940a6f` zararsız.
- **Worktree'ler:** `d7-devir` ve `g3-devir` (CTO belge işi). `fos-is-7-daaaac` (bugünkü uygulayıcı): temiz, uç `2bd3d7a`. Yarınki oturumdan önce kaldırılmalı; aynı dal iki worktree'de açılmaz. Ana kopya `main`'de ve temiz. Çalışan köprü, deneme ya da test süreci yok; yerel WIP yok.
- **Son test:** `dotnet test` 822/822 (`456f7df`, F0-2 Görev 2). Ürün kodu o commit'ten beri değişmedi.
- **F0-2 (#7, `durum:uygulama`):**
  - Görev 1–3 bitti, Görev 3'ün ara değerlendirmesi yorum 7196736630.
  - Sistem paketinin geçerli ACCEPT'i yorum 7196151825 (`dd5723f`; blob'lar `a52d975`, `78fc45f`).
  - Kurucunun makinesinde duranlar: S1 (`fos-ajan`), S2, S3, S8 (`C:\FounderOS` Deny), S9 (`C:\FOS-F02`). `F0-2.md` (`2bd3d7a`) defter tablosu bununla çelişiyor (S2, S9 ve S4f "yapılmadı" yazıyor; kapanış S9 için VAR diyor). PR #15 kabulünde açık bulgu.
  - Ölçülen, yalnız S8 altında doğrudan erişim reddidir. Dolaylı erişim (B4) ve varsayılan ACL (B2) açık; `.ssh` anahtarı satırı ACL çözümlemesidir (`F0-2/DUR-1`, denetçi dar ACCEPT, yorum 7201331786).
  - Kurucu kararı: Görev 4 (WSL, ayrı dağıtım) 27 Kasım'da yapılır, yeniden başlatma Görev 5'inkiyle birleşir.
  - Sıra: kurucu bugünkü uygulayıcıyı arşivler → yeni oturumda `/fos-is 7` → Görev 4, 5, 6 → PR kabulü (mimar ve denetçi).
- **F0-2b (#16, `durum:taslak`):** girdiler. P0: B4 (köprü vekil olarak kullanılabiliyor), B2 (`ProjectsRoot` ACL'i). B5 P1'dir (#7 yorum 7196736630); #16 tablosundaki P2 düzeltilecek. Plan Görev 6'dan sonra yazılır.
- **Geçiş (#10):** D1–D5 ve D7 geçti. D6'da listeleme ve teslim geçti; mesaj okumanın kanıtı dolaylı. D8 yanıtlandı (yorum 7201330954): D7 ikinci yarı ve D4 ACCEPT, D5 sınırlı ACCEPT, D6 PARTIAL_ACCEPT (nedensellik belirsiz). Tam kabul kurucunun.
- **Bekleyen denetçi yanıtları:** `DEVIR/G3-T2` (bu PR; T1 PARTIAL_ACCEPT, yorum 7201332827). D7, D8 ve `F0-2/DUR-1` yanıtlandı. KOORD-1 (#6): gece görevinin ilk yazma kanıtı 26 Kasım 23:50'de verildi; tam günlük sıfır taşıma ölçümü bekliyor.
- **Çalışma modeli:** gündüz kurucu "GitHub'a bak" der; gece bulut görevi çalışır (23:47–07:47, yalnız okuma, yorum ve belge PR'ı). Uygulayıcıyla bildirim mesajı kullanılır; dayanak her zaman GitHub yorumudur (K-017). Y-005 içindeki işler sorulmaz.
- **Geçerli yetkiler:** Y-005, Y-006, Y-007 (F0-2, gözetimli). Y-008, PR #14 birleşince geçerli olur. Seçenek A; B yoktur.
- **Bekleyen kurucu işleri ve kararları:**
  - PR #14'ün ve bu PR'ın birleşmesi.
  - Gerçek `AppData\Local\FounderOS` kanaryasının uygulama dışından silinmesi.
  - Görev 4–5 oturumu.
  - Yerel `deny` kuralları.
  - K5 kabulü ve A44.
- **Açık riskler:** N1 açık. B4 ve B2 P0. Gözetimsiz yürütme kapalı. `main` korumasız. Kurucunun `gh` girişi başka araçlarca da kullanılabiliyor.
- **Dersler (bugün):**
  - Üst klasöre konan Deny araçları bozdu. Ders: ajanın çalışma kökü varlık ağacının dışında olmalı.
  - Kurucuya önce somut adım ver ("anlamadım" geri bildirimi).
  - Betik değişince ACCEPT düşer; kısa ve dar yeniden inceleme işledi (S9, S4f).
- **Yeni oturumun ilk görevi:** `/fos-cto`, sonra:
  1. Denetçinin `DEVIR/G3-T2` yanıtı.
  2. #7'de yeni uygulayıcının Görev 4 izini izle.
  3. Görev 6'dan sonra PR #15 kabulü ve F0-2b planı.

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
