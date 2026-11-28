# SPRINT-1 / S5 kabul koşusu — rapor

Plan: `docs/superpowers/plans/2026-11-28-sprint-1-s5-kabul-kosusu.md` (blob `afbd384`). Issue: #44. Sprint: #28. Yetki: Y-010.

## Durum

Sürüyor — koşu 28 Kasım 10:45'te (UTC+3) kurucu başındayken başladı; sentetik proje `s5-not-defteri` ("Not Defteri S5").

## Kaldığı yer

- Son biten: denetim listesi 10. satır (11:02).
- Sıradaki: 11. satır (İstek ekle), sonra 12–18.
- Yarım kalan iş: koşu sürüyor; köprü açık (kurucu başında).

## Hazırlık

- Kapılar: plan blob `afbd384` tutuyor; onaylanan commit `b01453a` `origin/main`'in atası; `bridge/` ve `mobile/` `f6f4ca4` ile aynı.
- Telefon `adb devices` ile görünüyordu. `mobile/` içinde `flutter build apk --debug` (geçti), kurulum `adb install -r` (eşleşme verisi korunsun diye; bkz. sapmalar).
- Köprü worktree'deki `bridge/` içinden `dotnet run --project src/FounderOs.Bridge` ile, kurucunun mevcut kullanıcı ortam değişkenleriyle açıldı; `Bridge__AllowLocalDecisions` tanımsız (varsayılan `false`). Loopback ve Tailscale adresi dinleniyor, sağlık `200`.
- Koşu öncesi aktif proje yoktu (`Aktif 0/2`); A44'teki "Alışveriş Listesi" `stopped`, sınırı tutmuyor.

## Denetim listesi sonuçları

| # | Sonuç | Görülen |
|---|---|---|
| 1 | oldu | Projeler ekranı açıldı, dört eski proje listede, çökme yok. Bugün ekranı ilk açılışta "Köprüye ulaşılamadı. Bilgisayar açık ve Tailscale bağlı mı?" + "Yeniden dene" gösterdi: telefonda Tailscale kapalıydı (cihaz ağda "offline, last seen 14h ago"). Kurucu Tailscale'i açıp yeniden deneyince ekranlar yüklendi. Uygulama kusuru değil; hata metni doğru yönlendirdi |
| 2 | kısmen | Proje 10:50:40'ta açıldı (`201`); kurucu kartı "çalışıyor" durumunda gördü. Araştırma ve kapsam 1,5 dakikada bitti; 10:52'deki görüntüde kart zaten "Kapsam kararı", çubuk 3 parçalı, "2/3 · Kapsam". "1/3 · Araştırma" alt yazısı görüntüyle doğrulanamadı (çok kısa sürdü) |
| 3 | oldu | Ölçüm aşağıda. Ekran yarım saniyede açıldı, olaylar ≤2 sn'de listedeydi; yedi dakikalık kayıtta "Bağlantı koptu, yeniden deneniyor…" şeridi hiç görünmedi |
| 4 | kısmen | "Şu an" kartı uzun etkinlik metninde süreyi gösteriyor: "Mimar çalışıyor · README.md dosyasını okuyor · 1 dk", "Geliştirici çalışıyor · pubspec.yaml dosyasını okuyor · 1 dk" (metin iki satıra kırılınca süre sağda ayrı duruyor). Aşama başlar başlamaz da "1 dk" yazıyor (ilk saniyelerde "0 dk"/"şimdi" yerine). Dakikada bir artış: geliştirme sırasında izleniyor |
| 5 | oldu | Bugün: "Senden beklenen 1", kart "Kapsam kararı", cümle "Şef kapsamı yazdı ve "no-go" öneriyor.", altında ayrı satırda "2 dk önce". Durum satırı "Şef kararını bekliyor · Not Defteri S5 · Kapsam kararı" |
| 6 | oldu | "Kapsamı düzelt" sayfası açıldı; boş notla "Düzeltmeye gönder" kapalı (soluk), not yazılınca etkin. Gönderince (10:56:46) kapı kalktı, "Kapsam sürüyor", "Şef çalışıyor"; akışta "Düzeltme istedin · Silme onayı kalsın,notlara başlık alanı ekleme". Yeni kapsam ~20 sn'de geldi |
| 7 | oldu | Onaydan sonra (10:58:10) mimar çalıştı; çubuk "3/3 · Plan", akışta "Kapsamı onayladın" |
| 8 | oldu | Bugün: kart "Plan kararı", "Mimar · Planı yazdı", "1 dk önce"; durum satırı "Mimar kararını bekliyor · Not Defteri S5 · Plan kararı" (kapsam demiyor) |
| 9 | oldu | Onaydan sonra çubuk 5 parça, "İş 1/5 · İskelet ve boş not ekranı"; "Yol haritası" kartı ve "Tümü (5)"; takım şeridinde beş üye (Araştırmacı, Şef, Mimar, Geliştirici, İnceleyici) |
| 10 | oldu | "Tümü" → yol haritası; 5. işte (Düz metin dışa aktarma) "Çıkar" → "İşi çıkar" onay sayfası ("… yol haritasından çıkarılacak. Bu iş yapılmayacak.", Vazgeç / Çıkar). Onaydan sonra iş listeden kalktı, başlık "4 iş · 0 birleşti, 1 sürüyor, 3 sırada", çubuk 4 parça, "Tümü (4)"; köprüde madde `dropped` |
| 11 | — | |
| 12 | — | |
| 13 | — | |
| 14 | — | |
| 15 | — | |
| 16 | — | |
| 17 | — | |
| 18 | — | |

### 3. satır ölçümü

Yöntem: telefon ekranı `adb exec-out screencap` ile ~0,5 sn arayla kaydedildi (görüntüler depo dışında); zamanlar bilgisayar saatiyle.

- İlk açılış (kapsam kapısında, 10:53): 10:53:19,06'da yükleniyor göstergesi, 10:53:19,39'da ekran içerikle dolu (≈0,3 sn). Kapıdayken proje ekranı akış listesini göstermiyor (kapı kartı ve belgeler var), bu yüzden bu açılışta akış ölçülemedi.
- Aşama koşarken yeniden açılış (plan aşaması, 10:59): 10:59:02,4'te Projeler listesi, 10:59:04,3'te proje ekranı akışla dolu (son olay "README.md dosyasını okuyor · şimdi"). Arada "Akışa bağlanılıyor…" yazısı yakalanmadı; olaylar ≤1,9 sn'de geldi. 10:59:06,9'da plan kapısı ekrana kendiliğinden düştü.
- Düzelt sonrası (10:56:46): kapı kalkar kalkmaz ekran "Kapsam sürüyor" ve akışla çizildi; yeni etkinlik ("kapsam.md dosyasını okuyor") ~10 sn içinde göründü.
- Şerit: 10:52–11:03 arası bütün karelerde "Bağlantı koptu, yeniden deneniyor…" görünmedi.
- Köprü günlüğü: köprü üretim düzeyinde HTTP isteklerini günlüğe yazmıyor (yalnız `claude başladı (pid …)` satırları); akış isteği zamanları günlükten okunamadı. Ölçüm ekran kaydına dayanıyor.

## Plandan sapmalar

- Kurulum `flutter install` yerine `adb install -r build\app\outputs\flutter-apk\app-debug.apk` (aynı hata ayıklama derlemesi). Neden: `flutter install` önce eski sürümü kaldırır, eşleşme verisi silinir ve yeniden eşleştirme gerekirdi.
- 3. satırın akış ölçümü, ilk açılış kapıda olduğu için (kapı ekranı akışı göstermiyor) plan aşamasında yeniden açılışla yapıldı.
- 4. satır araştırma yerine plan ve geliştirme aşamalarında izlendi; araştırma 1,5 dakikada bitti.
- Telefona girdi gönderilmedi, karar uçları çağrılmadı; bütün dokunuşlar kurucunun.

## Gözlemler (kusur değil)

- 6. satırdaki örnek not ("notlara başlık alanı ekleme") iki anlama çekilebiliyordu; şef "başlık alanı ekle" diye okudu, yol haritasının 2. maddesi başlık içeriyor. Notu oturum önerdi; uygulama kusuru değil.
- Şef ilk kapsamda "No-go" önerdi; kapı kartında rozet olarak göründü.

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

- Bu oturuma "başındayım, başla" yazmak; telefonun USB ile bağlı ve kilidinin açık olması.
- Koşu boyunca telefondaki bütün dokunuşlar.

## Mimara sorular

Yok.
