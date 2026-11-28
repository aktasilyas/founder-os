# SPRINT-1 / S5: telefonda kabul koşusu (kurucu)

**Amaç:** K5 şirket sürecinin telefondan uçtan uca kullanılabildiğini kurucu kendi telefonunda görür. Bu bir uygulama planı değildir; kurucunun denetim listesidir. Kod değişmez. Bulgular issue #28'e yazılır; mimar düzeltme paketini oradan çıkarır.

**Ön koşul:** `main` `ed6b18a` ya da sonrası (S1–S4 birleşmiş). Mimarın koşusu: mobil `flutter test` 1132/1132, köprü `dotnet test` 826/826.

**Kurallar (K-024 şart 2):** köprü yalnız kurucu başındayken çalışır; yalnız sentetik proje (gerçek fikir ve işveren verisi yok). Koşu abonelik kotası harcar: tam bir zincir (araştırma → plan → iki iş) beklenir. Koşu bitince köprü kapatılır.

## Hazırlık (bilgisayarda, kurucu)

1. Köprüyü başlat: `bridge/README.md` "Çalıştırma" ve "Telefondan erişim (Tailscale)".
2. Telefonu USB ile bağla; `mobile/` içinde `flutter install` (ya da `flutter build apk --debug` çıktısını kur).
3. Uygulama eşleşmiş değilse Ayarlar'dan eşleştir (`bridge/README.md` "Telefon eşleştirmesi").

## Denetim listesi

Her satırda "oldu / olmadı" ve olmadıysa ne görüldüğü yeter. Ekran görüntüsü yardımcı olur.

| # | Yap | Beklenen |
|---|---|---|
| 1 | Uygulamayı aç (A43) | Bugün ekranı ve Projeler açılır; eski projeler listede; çökme yok |
| 2 | Küçük bir sentetik proje aç (ör. "Not Defteri: not ekle, listele, sil") | Proje "Araştırma"da; çubuk 3 parçalı, alt yazı "1/3 · Araştırma" |
| 3 | Proje ekranını ilk kez aç ve 30 sn izle (A38 madde 1) | Olaylar gelene dek "Akışa bağlanılıyor…" yazar. **Not al:** olaylar kaç saniyede geldi; "Bağlantı koptu, yeniden deneniyor…" şeridi göründü mü |
| 4 | Araştırma sürerken "Şu an" kartına bak (A38 madde 2) | Süre uzun etkinlik metninde de görünür; dakikada bir kendiliğinden artar |
| 5 | Kapsam kapısı gelince Bugün ekranına bak | Kart "Kapsam kararı"; cümlenin altında ayrı satırda "x dk önce" (A38 madde 4) |
| 6 | Kapsam kapısında **Düzelt** | "Kapsamı düzelt" sayfası; boş notla düğme kapalı; not yazıp gönderince kapı kalkar, şef yeniden çalışır; akışta "Düzeltme istedin · <not>" |
| 7 | Yeni kapsamı **Onayla** | Mimar çalışır; çubuk "3/3 · Plan" |
| 8 | Plan kapısı gelince Bugün ekranına bak | Kart "Plan kararı" ve "Mimar · Planı yazdı"; durum satırı "Mimar kararını bekliyor" (kapsam demez) |
| 9 | Plan kapısında **Onayla** | Çubuk iş sayısı kadar parçaya döner; "Yol haritası" kartı ve "Tümü (n)" görünür; takım şeridinde beş üye |
| 10 | **Tümü** → yol haritası; bekleyen bir işte **Çıkar** | Onay sorar; iş listeden kalkar; çubuktaki parça sayısı azalır |
| 11 | Yol haritasında **İstek ekle** | Not sayfası; gönderince yeni satır "İstek" etiketiyle sona eklenir |
| 12 | İlk iş koşarken Bugün ekranına bak (A38 madde 3) | Doğrulama sırasında alt yazı "<ad> · Doğrulama" (yalnız ad değil) |
| 13 | İlk işin kendiliğinden birleşmesini bekle | Proje ekranı ve Bugün ekranı kendiliğinden yenilenir; akışta "<iş> ana dala birleştirildi"; yol haritasında "Birleşti" |
| 14 | Birleşmiş işte **Düzeltme iste** | "Düzeltme iste" sayfası; gönderince "Düzeltme" etiketli iş sıranın başına girer |
| 15 | Proje menüsü → **Harcama** | Toplam token, ajan süresi, iş sayısı; "Role göre" ve "İşe göre" dolu; tutar cümlesi mantıklı |
| 16 | Projeler ekranında bekle (A38 madde 5) | Liste ~15 sn'de kendiliğinden güncellenir |
| 17 | Kalite eşiği kapısı gelirse | "Düzelt" / "Birleştir" / "Projeyi durdur"; "Eşiği geçemeyen" kutusu maddeleri gösterir. Gelmezse satırı "gelmedi" yaz |
| 18 | Koşu bitince: projeyi kaldır, köprüyü kapat | Proje listeden kalkar |

## Kabul

- **Kabul:** 1–16 "oldu" (17 gelmeyebilir). Kurucu #28'e "S5 kabul" yazar; mimar sprinti kapatır, `ROADMAP.md` ve `ACIK-KONULAR.md` (A38, A43) güncellenir.
- **Kusur varsa:** satır numarası ve görülenle #28'e yaz. Mimar tek düzeltme paketi (S6) planlar; sprintin sonu 4 Aralık.

## Bilinen sınırlar (kusur sayılmaz)

- Plan ve kalite eşiği kararının özel kart çizimleri (D11, D16) bu sprintte yok; mevcut karar kartı kullanılır (F0-4 ile gelir).
- Ofis sahnesi dört masalı; mimarın masası yok.
- A44: "Alışveriş Listesi" deneme projesi hâlâ birleştirme kapısındaysa aktif proje sınırında bir yer tutar; koşudan önce karara bağla ya da kaldır.
