# YEDEK-2 uygulama raporu

## Durum

Bitti. Mimarın bağımsız incelemesi ve Windows koşusu, Codex CTO’nun test matrisi karşı kontrolü ve denetçinin aynı teslim ucu için kabulü bekleniyor. [Issue #169](https://github.com/aktasilyas/founder-os/issues/169)

## Kaldığı yer

Negatif testler uygulamadan önce çalıştırıldı. Test ve uygulama commit’i `9222d3b4f76da9124b3a5b5ae81b067dcdfc64d8`. Teslim dalı `is/169-yedek-2`. Sıradaki adım aynı uçta bağımsız inceleme ve Windows doğrulaması.

Uygulama tabanı `13cd7fbfc4738d591e4b884f8814840431dc6f80`. Plan blob’u `ab496d0e6b033e27236bed37875172c243bc610b`, plan commit’i `3ef349725de6d78c547a01054cda25c7ba2bfd5f`. Denetçinin bu plan ucu için kabulü ve plan birleşmesi `33fc29219c339493f896236d7dab774b4ce7310c` doğrulandı. Birleşmeden uygulama tabanına köprü farkı yoktu. #169’un Sahiplik tablosu ve Y-029 platform kuyruğu bu kapsam için tek yazan olarak Codex Cloud’u gösteriyordu. [Plan kabulü](https://github.com/aktasilyas/founder-os/pull/170#issuecomment-7291098609) · [Tek yazan kaydı](https://github.com/aktasilyas/founder-os/issues/6#issuecomment-7291438587)

## Kabul matrisi

| Sentetik girdi | Yedek ve geri yükleme durumu | İç teşhis |
|---|---|---|
| Yetim olay | `IntegrityFailed` | `ForeignKeyCheckRejected SourceInspection` |
| Bozuk başlık ve kırpılmış SQLite dosyası | `IntegrityFailed` | `SqliteDatabaseError SourceInspection`, sırasıyla 26 ve 11 |
| `source_idea_id` sütunu zaten bulunan v5 dosyası | `IntegrityFailed` | `MigrationFailed Migration`, SQLite kodu 1 |
| İletisinde hedef yolu bulunan `FileNotFoundException` | `IoFailed` | `IoError Publication FileNotFoundException 0x80070002` |

Her vaka iki işlemde de hedef klasörünün boş kaldığını doğruladı. Sekiz bütünlük vakasında girdi baytları da karşılaştırıldı. Uygulama öncesi odaklı koşuda 43 test geçti. Sekiz vaka boş `Failure` alanında, iki redaksiyon vakası eksik neden ve aşamada kırıldı. Uygulama sonrası 53 odaklı test geçti.

`Failure` sabit neden ve aşama, istisna varsa tür, HResult ve genişletilmiş SQLite kodu taşır. Mevcut CLI ve çıkış kodu testleri, v5/v6 başarı senaryoları, checkpoint ve WAL/SHM/journal yarışları tam koşuda geçti.

## Linux doğrulaması

Codex Cloud Linux, .NET SDK `10.0.404`. Dört komut `bridge/` klasöründe çalıştırıldı.

| Komut | Sonuç |
|---|---|
| `dotnet restore --locked-mode` | Geçti |
| `dotnet build -warnaserror --no-restore` | Geçti, 0 uyarı, 0 hata |
| `dotnet format --verify-no-changes --no-restore` | Geçti |
| `dotnet test FounderOs.Bridge.sln --no-build --no-restore` | 1.224 geçti, 0 başarısız, 3 atlandı, 1.227 toplam |

Atlanan üç mevcut Windows testi `Job_add_failure_throws_containment_exception`, `Timeout_kills_and_throws` ve `Child_does_not_see_parent_canary_variable`.

## Windows doğrulaması

Bu görev Linux’ta çalıştı. Teslim ucu için Windows sonucu henüz yok. Bağımsız koşuda aynı dört komutun sonuçları ve test sayıları ayrı kaydedilecek.

## Plandan sapmalar

Uygulama kapsamı planla uyumlu. Geçiş fikstürü, sentetik v4 kopyası güncel şemaya yükseltilip `user_version` değeri 5’e çekilerek kuruldu. v5 → v6 geçişinin eklediği tek sütun böylece v5 kaynakta önceden bulunuyor. Fikstürün yalnız kendi bağlantı havuzu temizlendi.

## Sorunlar

Uygulama sırasında beklenen kırmızı testler dışında başarısız denetim görülmedi.

## Ertelenen bulgular

Yeni bulgu yok.

## İlyas’tan beklenen

Bağımsız inceleme ve aynı uçtaki denetçi kabulü sonrasında teslim kararı.

## Mimara sorular

Açık soru yok.
