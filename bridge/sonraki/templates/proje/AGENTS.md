# {{PROJE_ADI}}

Bu proje Founder OS köprüsüyle açıldı. Fikir: {{FIKIR}}

## Klasörler
- `cikti/` köprünün yazdığı belgeler. Elle değiştirilmez.
  - `arastirma.md`, `kapsam.md`: keşif.
  - `mimari.md`, `yol-haritasi.md`, `kararlar.md`: teknik kararlar, sıralı iş listesi, İlyas'ın notları.
  - `ozellikler/<no>-<ad>/`: her iş için `gorev.md`, `gelistirme.md`, `dogrulama.md`, `inceleme.md`, `degisiklik.patch`.
- Kod kökte durur; yapı `cikti/mimari.md` içindeki düzeni izler.

## Kurallar
- Kapsam `cikti/kapsam.md`, teknik kararlar `cikti/mimari.md` içindedir; orada olmayan özellik ve paket eklenmez.
- Her iş kendi görev tanımındaki "Dokunulacak yerler" alanında kalır.
- Her davranış bir testle gelir. Test kapatılmaz.
- Gizli anahtar ve kişisel veri repoya girmez.
- Ana dal `main`. İşler `ozellik/…` dallarında yazılır; commit, dal ve birleştirmeyi köprü yapar. Kalite eşiğini geçen iş kendiliğinden birleşir, geçemeyen İlyas'a gelir.
