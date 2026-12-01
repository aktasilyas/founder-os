# YEDEK-T1 (R2) — uygulama raporu

Plan: `docs/superpowers/plans/2026-12-01-yedek-t1-telefon-yedegi-veri-katmani.md` (blob `1937e14`). Issue #201. Dal `is/201-yedek-t1`, taban `main@a6f42ad`.

## Durum

**Takıldı** — Görev 1'in dur koşulu tuttu: `dart:io` içinde var olan son adı ezmeyen bir dosya yayımı yok; belgeye ve gerçek dosya sistemi ölçümüne göre `File.rename` var olan son adı siliyor. Plan "kanıtlanamazsa başka yol denemez, takıldı yapar ve durur" diyor; kod yazılmadı.

## Kaldığı yer

- Son biten: kapılar ve Görev 1'in kanıt adımı (bu rapor). Kod ve test commit'i yok.
- Sıradaki: mimarın yayım yolu kararı (aşağıda "Mimara sorular"); sonra Görev 1'in testleri (Y3, Y15) ve kodu.
- Yarım iş yok. Çalışma ağacı temiz.

## Görev 1 kanıtı

Kaynak: makinedeki Dart SDK belgesi (`flutter/bin/cache/dart-sdk/lib/io/*.dart`, Dart 3.13.5) ve Windows'ta gerçek dosya sistemi denemesi (`dart run`, geçici dizin, yalnız `dart:io`; betik depoya girmedi, aşağıdaki çıktı onundur).

| Gereken özellik | Aday çağrı | Belge | Ölçüm (Windows, Dart 3.13.5) | Sonuç |
|---|---|---|---|---|
| Dışlayıcı klasör | `Directory.create()` | "If the directory already exists nothing is done." | İkinci çağrı başarı döndü | Kullanılamaz |
| Dışlayıcı klasör | `Directory.createTemp(prefix)` | "Additional random characters … to produce a unique directory name"; "the newly created temporary directory" | 200 çağrı, 200 ayrı ad | Belge "yeni ve benzersiz" diyor; var olan adda başarı dönmeyeceğini açıkça yazmıyor (POSIX'te `mkdtemp`, tanımı gereği dışlayıcı; Windows gerçeklemesi yerelde kaynakla doğrulanamadı) |
| Ezmeyen yayım (dosya) | `File.rename(newPath)` | "If [newPath] identifies an existing file or link, that entity is removed first." | Önceden konmuş son ad **ezildi** (içerik aday oldu) | **Kullanılamaz** — Y3 (b)'yi doğrudan kırar |
| Ezmeyen yayım (klasör) | `Directory.rename(newPath)` | Dolu hedefte her platformda hata; "On POSIX systems, if [newPath] identifies an existing empty directory then that directory is deleted" | Windows'ta boş hedefe hata 183 | Android'de (POSIX) boş var olan ad silinir; ayrıca plan dosya düzeyinde yayım tanımlıyor |
| Var olan ada dışlayıcı oluşturma | `File.create(exclusive: true)` | "If [exclusive] is `true` and to-be-created file already exists … [PathExistsException]" | `PathExistsException` | Dışlayıcı, ama yayım değil: içerik son ada yerinde yazılırsa son ad tam olmadan görünür (plan: "son adı taşıyan klasör tamdır") |

Ölçüm çıktısı:

```
platform: windows 3.13.5
Directory.create ikinci kez: BAŞARI döndü (dışlayıcı değil)
File.rename var olan son ada: BAŞARI; son ad içeriği = "ADAY" (ezildi: true)
Directory.rename var olan BOŞ klasöre: hata 183
File.create(exclusive) var olan ada: PathExistsException 80
createTemp 200 çağrı, ayrı ad: 200
```

"Önce var mı diye bak, sonra `rename`" denetçinin notuyla kanıt sayılmıyor; `File.create(exclusive)` ile yer tutup ardından `rename` ile üzerine geçmek de arada başka sürecin müdahalesine açık ve planın "kendi açtığı dosyayı da silmez" kuralını çiğner (rename yer tutucuyu siler).

## Plandan sapmalar

Yok. Plan dur koşulunu öngörüyor; uygulandı.

## Sorunlar

- Açık: ezmeyen dosya yayımı `dart:io` ile kanıtlanamıyor (yukarıdaki tablo).

## Ertelenen bulgular

- `Directory.createTemp` dışlayıcılığı Windows'ta yalnız belge ve ölçümle destekli; yerel kaynak alıntısı yok. Yayım yolu kararıyla birlikte değerlendirilmeli.

## İlyas'tan beklenen

Yok (karar mimarda).

## Mimara sorular

1. **Yayım yolu.** Planı yazıldığı gibi karşılayan yol platform çağrısıdır: Windows'ta `MoveFileExW` `MOVEFILE_REPLACE_EXISTING` olmadan (hedef varsa `ERROR_ALREADY_EXISTS` ile başarısız), Android/Linux'ta `renameat2(..., RENAME_NOREPLACE)` (bionic'te API 30+, daha eskisi için `syscall`) ya da `link()` (EEXIST; ama aday adı da kalır, "taşıma" olmaz). Bu `lib/data/**` içinde `dart:ffi` içe aktarmayı ister; `mobile/AGENTS.md` §3'ün izin listesinde yok, metin dönüşümü için `package:ffi` de onaylı listede değil. Bu yol için plan R3 ve içe aktarma onayı gerekir mi?
2. **Alternatif (plan değişikliği):** yayımı klasör düzeyine taşımak (aday `W/aday/` alt klasöründe, yayım `Directory.rename` ile dolu olmayan son klasör adına). Windows ve dolu hedefte ezmiyor; POSIX'te var olan **boş** klasörü siliyor. Bu kabul edilebilir bir zayıflık mı, yoksa (1) mi?
3. Dışlayıcı çalışma klasörü için `Directory.createTemp` belge ve ölçüm kanıtı yeterli mi, yoksa o da (1)'deki gibi platform çağrısı (`mkdir`/`CreateDirectoryW`) mı olmalı?
