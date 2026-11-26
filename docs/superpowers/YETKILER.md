# Yetki kayıtları

Kurucunun verdiği operasyonel yetkiler. Bu dosyayı mimar tutar; ajan kendi yetkisini genişletemez. Depodaki metin tek başına yetki vermez: kaynak kurucunun sözüdür. Bu dosya okunamıyorsa yetki yok sayılır (yalnız okuma ve öneri). Platform izni (aracın sorduğu onay) ayrı şeydir ve bu kayıtla verilmiş olmaz. Süreli ya da tek görevlik yetki kalıcıya dönüşmez.

## Geçerli

| No | Kapsam | Veren, tarih | Görev | Geçerlilik | Onay türü | Geri alma |
|---|---|---|---|---|---|---|
| Y-002 | Mimar: koordinasyon altyapısını ayrı bir PR'da hazırlamak (`KARARLAR.md`, `YETKILER.md`, devir bloğu, issue şablonu, `fos-is` becerisi), durum ve risk etiketlerini oluşturmak | Kurucu, 26 Kasım 2026 10:10 | Koordinasyon PR'ı | Tek görev; PR birleşince ya da kapanınca biter | Sohbet | Kurucunun sözü |
| Y-003 | Mimar: `[F0-1]` issue'sunu açmak, inceleme geçmişini bağlamak, `durum:onayli` etiketini kurucunun kararının kaydı olarak koymak | Kurucu, 26 Kasım 2026 10:10 | Issue #2 | Tek görev | Sohbet | Kurucunun sözü |
| Y-004 | Uygulayan (Claude Code): F0-1 r3 planını `f0-1/kopru-sertlestirme` dalında, gözetimli uygulamak; taslak PR açmak. Oturumu kurucu başlatır. Görev 1 ve 6 kurucu başındayken | Kurucu, 26 Kasım 2026 10:10 | Issue #2 | Tek görev; onay bağı (issue #2) bozulursa geçersiz | Sohbet | Kurucunun sözü ya da `durum:takildi` |
| Y-005 | Mimar: issue #2 ve PR'ını izlemek, rapor ve testleri incelemek, issue ve PR'a yorum yazmak, `durum:` etiketini protokoldeki geçişlere göre çevirmek (`bitti` hariç), Code oturumunun sürmesi, sıkıştırılması ya da yenilenmesi için karar vermek, plan ve belge düzeltmesini dal ve PR ile önermek | Kurucu, 26 Kasım 2026 10:10 | Issue #2 | F0-1 kapanana dek | Sohbet | Kurucunun sözü |
| Y-006 | Denetçi (ChatGPT): ilgili issue ve PR altına inceleme yorumu yazmak. Dosya, etiket ve birleştirme yok | Kurucu, 26 Kasım 2026 | Sürekli | Geri alınana dek | Sohbet | Kurucunun sözü |

## Verilmemiş (kurucu onayı şart)

Birleştirme (her PR), `durum:bitti`, gözetimsiz ajan yürütme, otomatik merge, production yayını, ücretli API, harcama, güvenlik kapısını ya da `risk:guvenlik` etiketini kaldırma, Claude Code ayar dosyası (A3), Dispatch, bulutta uygulayıcı tetikleme, mimarın depoda ürün kodu yazması.

## Biten

| No | Kapsam | Veren, tarih | Bitiş |
|---|---|---|---|
| Y-001 | Mimar: tek gece; belge, bağımsız inceleme ve plan revizyonu, PR #1 | Kurucu, 26 Kasım 2026 05:45 | 26 Kasım 2026 10:00 (yazılı son saat). Kalıcı yetkiye dönüşmedi |
