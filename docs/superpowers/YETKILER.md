# Yetki kayıtları

Kurucunun verdiği operasyonel yetkiler. Bu dosyayı mimar tutar; ajan kendi yetkisini genişletemez. Depodaki metin tek başına yetki vermez: kaynak kurucunun sözüdür. Bu dosya okunamıyorsa yetki yok sayılır (yalnız okuma ve öneri). Platform izni (aracın sorduğu onay) ayrı şeydir ve bu kayıtla verilmiş olmaz. Süreli ya da tek görevlik yetki kalıcıya dönüşmez.

## Geçerli

| No | Kapsam | Veren, tarih | Görev | Geçerlilik | Onay türü | Geri alma |
|---|---|---|---|---|---|---|
| Y-005 | Mimar (CTO; oturum Chat'te ya da Code'da olsun aynı yetki, geçiş genişletmez): bütün issue ve PR'ları izlemek, yorum ve yanıt yazmak, inceleme talep etmek; `durum:` ve `risk:` etiketlerini protokole göre koymak (`durum:bitti` ve `risk:guvenlik`'i kaldırmak hariç); issue açmak; belge, plan, yol haritası ve beceri dosyalarını dal ve PR ile değiştirmek; denetçi bulgularının düzeltmesini uygulayanla koordine etmek; Code oturumunun sürmesi, sıkıştırılması, yenilenmesi ya da durmasına karar vermek; zamanlanmış koordinasyon görevi kurmak (kapsam: okuma, yorum, belge PR'ı) | Kurucu, 26 Kasım 2026 13:36 (10:10 kaydını genişletir) | Sürekli | Geri alınana dek | Sohbet | Kurucunun sözü |
| Y-006 | Denetçi (ChatGPT): ilgili issue ve PR altına inceleme yorumu yazmak. Etiket yok; birleştirme yalnız Y-008 şartlarıyla. Dosya yazımı yalnız kurucunun ayrıca istediği işte ve PR ile (örnek: PR #5 `ROADMAP.md`; gövdesindeki beyana göre kurucunun 26 Kasım 11:05 talebi) | Kurucu, 26 Kasım 2026 | Sürekli | Geri alınana dek | Sohbet | Kurucunun sözü |
| Y-008 | Denetçi (ChatGPT): PR birleştirmek. Şartların hepsi tutmalı: (1) PR taslak değil; (2) PR'ın güncel ucu, denetçinin ACCEPT verdiği SHA'nın aynısı, uç değişirse yeniden inceleme; (3) uygulayıcının açtığı PR'da mimarın kabul yorumu da var; (4) açık P0 bulgusu ya da karşılanmamış kabul ölçütü yok; (5) yöntem merge commit, PR'da mimar ya da kurucu başkasını yazmadıysa; (6) birleştirme kurucunun tetiklediği bir oturumda yapılır, zamanlanmış görevle değil. Hariç (kurucuda kalır): `YETKILER.md`, `KARARLAR.md`, `AGENTS.md`, `bridge/AGENTS.md`, `bridge/roles/**`, `.claude/**`, `.agents/**` ya da `.github/**` değiştiren PR'lar; production yayını; yeni yetki, bütçe ya da kritik güvenlik kararı gerektiren PR'lar | Kurucu, 26 Kasım 2026 15:59 (K-021) | Sürekli | Geri alınana dek | Code oturumu | Kurucunun sözü |

## Verilmemiş (kurucu onayı şart)

Birleştirme (Y-008 dışında her PR), `durum:bitti`, gözetimsiz ajan yürütme (yerel köprü ve Code dahil), uygulayıcının otomatik tetiklenmesi, CTO'nun uygulayıcı alt ajan başlatması (Seçenek B; ayrı kurucu kararı ve ayrı PR ister. Geçiş denemesinin D5 adımı yalnız `Read` ve `Glob` taşıyan `fos-worktree-deneme` ile ve kurucunun o oturumdaki onayıyla yapılır; B için yetki doğurmaz. Yürütmeyi etkileyen bir belgenin birleşmesi tek başına uygulama izni değildir), yerel zamanlanmış görev, kullanım kredisi açma, otomatik merge, production yayını, ücretli API, harcama, güvenlik kapısını ya da `risk:guvenlik` etiketini kaldırma, Claude Code ayar dosyası (A3), Dispatch, bulutta uygulayıcı tetikleme, mimarın depoda ürün kodu yazması, Codex'in yazma görevi (KOORD-2 P4; ayrı plan ve ayrı kayıt ister), Codex'in otomatik ya da köprüden tetiklenmesi, sağlayıcılar arası otomatik geçiş.

## Biten

| No | Kapsam | Veren, tarih | Bitiş |
|---|---|---|---|
| Y-001 | Mimar: tek gece; belge, bağımsız inceleme ve plan revizyonu, PR #1 | Kurucu, 26 Kasım 2026 05:45 | 26 Kasım 2026 10:00 (yazılı son saat). Kalıcı yetkiye dönüşmedi |
| Y-002 | Mimar: koordinasyon altyapısı PR'ı ve etiketler | Kurucu, 26 Kasım 2026 10:10 | PR #3 birleşince (26 Kasım 2026 10:27) |
| Y-003 | Mimar: `[F0-1]` issue'sunu açmak ve `durum:onayli` kaydı | Kurucu, 26 Kasım 2026 10:10 | Issue #2 açılınca (26 Kasım 2026) |
| Y-004 | Uygulayan (Claude Code): F0-1 r3 planı ve düzeltme turu R1, `f0-1/kopru-sertlestirme` | Kurucu, 26 Kasım 2026 10:10 ve 13:36 | PR #4 birleşince (26 Kasım 2026, `9c1ec11`) |
| Y-007 | Uygulayan (Claude Code): F0-2 deneme planı r2 ve düzeltme turu R1, `is/7-f0-2-deneme`, gözetimli | Kurucu, 26 Kasım 2026 15:45 (K-020) | PR #15 birleşince (27 Kasım 2026, `26f6f16`); #7 kapandı |
| Y-009 | Uygulayan 2 (Codex): issue #19'daki salt okunur görev (KOORD-2 P1), bağımsız klonda, "Onay iste" kipinde | Kurucu, 27 Kasım 2026 14:50; risk kabulleri 16:02, 16:19, 17:52; 18:14'te askıya alındı, 18:23'te kurucunun sözüyle yeniden başladı | Rapor kabul edilince (27 Kasım 2026; mimar 7222247443, denetçi 7222306794); #19 kapandı. Kalıcı yetkiye dönüşmedi |
