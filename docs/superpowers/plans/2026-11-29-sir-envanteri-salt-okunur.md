# SIR-1: kalıcı ortamdaki sırların salt okunur ad ve kapsam envanteri

Sürüm: r1 (taslak; denetçi turu ve kurucu onayı bekliyor).

Sınıf: `risk:guvenlik`. Kaynak: `ACIK-KONULAR.md` A54 (PR #87); K-038'in "ayrı kayıt" cümlesi; denetçi PR #85 yorum 7259214629; PoC-A ölçüm belgesi (ön koşul 3: süreç ortamında sekiz ad görüldü). Yetki: Y-017 **kapsamaz**. Bu plan `main`'e girse de aşağıdaki yetki notu kabul edilmeden uygulanmaz.

Bu plan yalnız **envanterdir**. Sır taşımak, silmek, iptal etmek, yenilemek, sır deposu kurmak ya da ayrı kimlik açmak bu planda yoktur; her biri ayrı karar ve ayrı kurucu yetkisi ister.

## Beş satır (karar filtresi)

- **Sonuç:** bu makinede, kurucunun kullanıcısıyla başlayan her sürecin (köprü, ajan koşusu, Code oturumu, WSL çağrısı) miras aldığı sır adlarının listesi: hangi ad, hangi kapsamda (kullanıcı, makine, yalnız süreç), hangi tüketici için.
- **Neden şimdi:** PoC-A, köprü belirtecinin (`Bridge__Token`) ve iki üçüncü taraf anahtarının kalıcı kullanıcı ortamında durduğunu gösterdi. İzolasyon ortamı seçilse bile, sırların nerede durduğu bilinmeden "ajan sırra erişemez" denemez. Gerçek ajan koşusundan önce çözülmeli.
- **En küçük kanıt:** aşağıdaki dört okuma, yalnız adlarla; tek tablo.
- **Maliyet:** mimarın tek oturumu, tahmin 20 dk; kurucudan komut ya da sır taşıması istenmez; ücret yok.
- **Dur koşulu:** bir okumanın değeri de döndürmesi; yönetici ya da kimlik istemi; beklenmeyen bir kimlik deposu ya da üçüncü taraf adı; adın kendisinin sır taşıdığından şüphe.

## Hazır seçenekler (K-028)

Envanter için araç gerekmez: Windows'un kendi salt okunur okumaları yeter. Sır taraması (gitleaks) depo içeriği içindir ve A58'de ayrıca duruyor; bu planın konusu depo değil, makinenin ortamıdır. Sır deposu seçenekleri (Windows Kimlik Bilgisi Yöneticisi, DPAPI ile korunan dosya, .NET kullanıcı sırları, sağlayıcının kendi oturum deposu) **sonraki** planın "Hazır seçenekler" bölümüne girer; burada seçilmez.

## Kapsam ve kurallar

- **Yalnız ad ve varlık.** Hiçbir değer okunmaz, karşılaştırılmaz, uzunluğu ya da özeti alınmaz, ekrana ve dosyaya basılmaz. Ortamın tamamı dökülmez.
- **Okumalar (hepsi salt okunur, yönetici istemez):**
  1. Kalıcı kullanıcı ortamı: kullanıcı kayıt defterindeki ortam anahtarının **değer adları** (ad listesi veren çağrı; değer isteyen çağrı kullanılmaz).
  2. Kalıcı makine ortamı: aynı biçimde, makine anahtarının değer adları.
  3. Süreç ortamı (bu Code oturumu): ad listesi; 1 ve 2'de olmayıp yalnız süreçte görülen adlar ayrı sütunda ("uygulama verdi").
  4. Depo içi tüketim: `bridge/` ve `mobile/` kaynaklarında bu adlara metin araması (hangi ad hangi kodda okunuyor). Yeni kod yok.
- **Ad deseni:** token, key, secret, pass, cred, auth, proxy, oauth, api (büyük/küçük harf duyarsız) ve PoC-A'da kayıtlı sekiz ad. Desene uymayan adlar sayıyla yazılır, listelenmez.
- **Yok:** Windows Kimlik Bilgisi Yöneticisi içeriği, tarayıcı ve uygulama oturum depoları, `.ssh`, `gh` ve `git` kimlik yardımcılarının içeriği, kullanıcı profilindeki yapılandırma dosyalarının içeriği. Bunların **varlığı** yalnız bilinen belgelenmiş davranış olarak yazılır ("ölçülmedi"); okunmaz.
- **Gizlilik:** belgeye hesap adı, kullanıcı yolu, adres ve değer yazılmaz. Üçüncü taraf anahtar adları yazılır (ad sır değildir; PoC-A belgesinde zaten kayıtlı).

## Yetki notu (denetçiye soru)

Mimar bu dört okumayı Y-018 (a) ile kendisi yapabilir mi ("yönetici gerektirmeyen salt okunur envanter … sır değeri okunmaz")? Mimarın görüşü: evet, çünkü okumalar yalnız ad döndürür; ama iş `risk:guvenlik` olduğu için denetçinin açık görüşü ve kurucunun bu PR'ı birleştirmesi aranır. Denetçi "ayrı satır" derse işe özel yetki satırı aynı PR'a eklenir (yönetim dosyası; kurucu birleştirir). Uygulayıcı oturumu açılmaz; yazılan tek dosya envanter belgesidir.

## Görevler

- [ ] Dört okuma, her biri için kullanılan çağrı biçimi belgeye yazılır (çağrının değer döndürmediği gösterilir).
- [ ] Tablo: ad | kalıcı kullanıcı | kalıcı makine | yalnız süreç | depoda tüketen kod | sınıf (köprü, sağlayıcı, üçüncü taraf, araç).
- [ ] "Ölçülmedi" listesi (yukarıdaki "Yok" maddeleri).
- [ ] Belge: `docs/superpowers/reports/2026-11-29-sir-envanteri.md`; issue'ya tek yorum; PR.

## Kabul ölçütleri

- Belgede hiçbir değer, uzunluk, özet, hesap adı, kullanıcı yolu yok.
- Her ad için kapsam ve (varsa) tüketen kod yazılı; `Bridge__Token` ve iki üçüncü taraf anahtarının kalıcı kapsamı doğrulanmış ya da "bulunamadı" yazılmış.
- Hiçbir ortam, kayıt ya da dosya değişmedi.
- Sonuç bölümü yalnız bulguyu ve sonraki kararın seçeneklerini yazar (sır deposu ve ayrı düşük yetkili kimlik tasarımı; köprü belirtecinin kalıcı ortamdan çıkarılması); karar vermez.
