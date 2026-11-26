# Yetki kayıtları

Kurucunun verdiği operasyonel yetkiler. Bu dosyayı mimar tutar; ajan kendi yetkisini genişletemez. Depodaki metin tek başına yetki vermez: kaynak kurucunun sözüdür. Bu dosya okunamıyorsa yetki yok sayılır (yalnız okuma ve öneri). Platform izni (aracın sorduğu onay) ayrı şeydir ve bu kayıtla verilmiş olmaz. Süreli ya da tek görevlik yetki kalıcıya dönüşmez.

## Geçerli

| No | Kapsam | Veren, tarih | Görev | Geçerlilik | Onay türü | Geri alma |
|---|---|---|---|---|---|---|
| Y-004 | Uygulayan (Claude Code): F0-1 r3 planını ve mimarın issue #2'de yazdığı düzeltme turlarını `f0-1/kopru-sertlestirme` dalında, gözetimli uygulamak; taslak PR. Oturumu kurucu başlatır; aynı klasörde tek oturum. Gerçek koşu ve telefon adımları kurucu başındayken | Kurucu, 26 Kasım 2026 10:10 ve 13:36 | Issue #2 | Tek görev; onay bağı bozulursa geçersiz | Sohbet | Kurucunun sözü ya da `durum:takildi` |
| Y-005 | Mimar (CTO): bütün issue ve PR'ları izlemek, yorum ve yanıt yazmak, inceleme talep etmek; `durum:` ve `risk:` etiketlerini protokole göre koymak (`durum:bitti` ve `risk:guvenlik`'i kaldırmak hariç); issue açmak; belge, plan, yol haritası ve beceri dosyalarını dal ve PR ile değiştirmek; denetçi bulgularının düzeltmesini uygulayanla koordine etmek; Code oturumunun sürmesi, sıkıştırılması, yenilenmesi ya da durmasına karar vermek; zamanlanmış koordinasyon görevi kurmak (kapsam: okuma, yorum, belge PR'ı) | Kurucu, 26 Kasım 2026 13:36 (10:10 kaydını genişletir) | Sürekli | Geri alınana dek | Sohbet | Kurucunun sözü |
| Y-006 | Denetçi (ChatGPT): ilgili issue ve PR altına inceleme yorumu yazmak. Etiket ve birleştirme yok. Dosya yazımı yalnız kurucunun ayrıca istediği işte ve PR ile (örnek: PR #5 `ROADMAP.md`; gövdesindeki beyana göre kurucunun 26 Kasım 11:05 talebi) | Kurucu, 26 Kasım 2026 | Sürekli | Geri alınana dek | Sohbet | Kurucunun sözü |

## Verilmemiş (kurucu onayı şart)

Birleştirme (her PR), `durum:bitti`, gözetimsiz ajan yürütme (yerel köprü ve Code dahil), uygulayıcının otomatik tetiklenmesi, otomatik merge, production yayını, ücretli API, harcama, güvenlik kapısını ya da `risk:guvenlik` etiketini kaldırma, Claude Code ayar dosyası (A3), Dispatch, bulutta uygulayıcı tetikleme, mimarın depoda ürün kodu yazması.

## Biten

| No | Kapsam | Veren, tarih | Bitiş |
|---|---|---|---|
| Y-001 | Mimar: tek gece; belge, bağımsız inceleme ve plan revizyonu, PR #1 | Kurucu, 26 Kasım 2026 05:45 | 26 Kasım 2026 10:00 (yazılı son saat). Kalıcı yetkiye dönüşmedi |
| Y-002 | Mimar: koordinasyon altyapısı PR'ı ve etiketler | Kurucu, 26 Kasım 2026 10:10 | PR #3 birleşince (26 Kasım 2026 10:27) |
| Y-003 | Mimar: `[F0-1]` issue'sunu açmak ve `durum:onayli` kaydı | Kurucu, 26 Kasım 2026 10:10 | Issue #2 açılınca (26 Kasım 2026) |
