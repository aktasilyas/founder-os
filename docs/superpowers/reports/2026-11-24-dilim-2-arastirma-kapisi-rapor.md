# Dilim 2 (Araştırma Kapısı) — rapor

Plan: `docs/superpowers/plans/2026-11-24-dilim-2-arastirma-kapisi.md` · Commit'ler: `c16fd93..e109747` (6 adet)

Bu rapor, uygulayan ajanın İlyas üzerinden aktarılan teslim özetinden ve mimarın incelemesinden derlendi. Sonraki raporları uygulayan ajan kendisi tutar (`AGENTS.md`, Çalışma protokolü).

## Durum

Kod bitti; dilim bitmedi. Planın tanımına göre dilim, İlyas'ın gerçek bir fikri uçtan uca geçtiğinde biter.

## Mimar incelemesi (24 Kasım 2026, `e109747`)

Linux çalışma alanında koşuldu: 97 testin 97'si geçti; tip kontrolü, lint ve üretim derlemesi temiz. Arayüz tarayıcıda görülmedi, yalnızca kod okundu.

| Kontrol | Sonuç |
|---|---|
| K7: `fos` yalnızca `idea list`, `idea show`, `research submit` tanıyor | Geçti |
| `fos` üzerinden gelen her dosya ajan çıktısı olarak kaydediliyor | Geçti |
| K3 yalnızca bu araştırma turunda kabul edilmiş dosyayla karşılanıyor | Geçti |
| Kaynak linkleri yeni sekmede, `rel="noopener noreferrer"` ile | Geçti |
| "AI önerisi" ve "zayıf sinyal" etiketleri | Geçti |
| Karar formunda gerekçe boş başlıyor | Geçti |
| Kaynak linki tam bir adres olmalı | **Kaldı:** `https://` gibi içi boş adres şemadan geçiyor (aşağıda) |

## Plandan sapmalar

| Sapma | Neden | Mimar kararı |
|---|---|---|
| Kaynak linki kuralı plandaki gevşek haline döndürüldü | Skill iskeletindeki örnek kayıtlar `https://` içeriyordu; daha sıkı kural iskelet testini kırdı | Hata planda. İskelet boş dizilere çevrildi; kural düzeltme planında sıkılaşacak |
| Servise `rejectReason` metodu eklendi | Reddedilen dosyanın gerekçesini göstermek için | Kabul |
| Karar formunun diyalog dışında çalışan biçimi | İnceleme sayfası kullanıyor | Kabul |

## Sorunlar

Çözülenler; her biri önce başarısız olan bir testle doğrulandı:

- Yeniden açılan fikir önceki turun kabul edilmiş dosyasını güncel gösteriyordu.
- Windows PowerShell'in BOM ile yazdığı JSON "Geçersiz JSON" diye reddediliyordu.
- `--source me` ile gönderilen dosya olay kaydına kullanıcı yazmış gibi düşüyordu.
- `process.exit` Windows'ta `fos` çıktısını kesebiliyordu.

Açık kalan yok.

## Ertelenen bulgular

`docs/superpowers/ACIK-KONULAR.md` dosyasına taşındı: A2, A3, A4, A5, A6.

## İlyas'tan beklenen

1. Gerçek bir fikri uçtan uca geçirmek: araştırmaya al, "Ajana ver", dosyayı incele, kabul ya da reddet, kendi gerekçenle karar ver.
2. İlk kullanımdan üç not: araştırma kaç dakika sürdü, doğrulayıcı kaç kez geri çevirdi, dosyada işe yaramayan bölüm var mı.

## Mimara sorular

Yok.
