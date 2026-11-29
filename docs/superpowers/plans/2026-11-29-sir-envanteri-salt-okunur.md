# SIR-1: kalıcı ortamdaki sırların salt okunur ad ve kapsam envanteri

Sürüm: r2. r1: denetçi `SIR-1/PLAN` T1 ADAPT / CHALLENGE (PR #88 yorum 7259922108); r2 iki dar düzeltmeyi işler (okuma kuralları; işe özel yetki).

Sınıf: `risk:guvenlik`. Kaynak: `ACIK-KONULAR.md` A54; K-038'in "ayrı kayıt" cümlesi; denetçi PR #85 yorum 7259214629; PoC-A ölçüm belgesi (ön koşul 3: süreç ortamında sekiz ad görüldü). Yetki: Y-017 **kapsamaz**; Y-018 (a) tek başına bu işin yetkisi sayılmaz. İşe özel satır: **Y-023** (bu planın blobuna bağlı; K-039). Kurucunun mimar oturumundaki açık başlangıcı olmadan uygulanmaz.

Bu plan yalnız **envanterdir**. Sır taşımak, silmek, iptal etmek, yenilemek, sır deposu kurmak ya da ayrı kimlik açmak bu planda yoktur; her biri ayrı karar ve ayrı kurucu yetkisi ister. Sırların ortamda bulunması sızıntı kanıtı değildir.

## Beş satır (karar filtresi)

- **Sonuç:** bu makinede, kurucunun kullanıcısıyla başlayan bir sürecin (köprü, ajan koşusu, Code oturumu, WSL çağrısı) varsayılan olarak miras alabileceği sır adlarının listesi: hangi ad, hangi kapsamda (kalıcı kullanıcı, kalıcı makine, yalnız bu oturumun süreci), hangi tüketici için. Ölçülen yalnız kayıt kapsamı ve bu oturumdur; öteki süreçlerin fiilen ne aldığı ölçülmez.
- **Neden şimdi:** PoC-A, köprü belirtecinin (`Bridge__Token`) ve iki üçüncü taraf anahtarının kalıcı kullanıcı ortamında durduğunu gösterdi. İzolasyon ortamı seçilse bile, sırların nerede durduğu bilinmeden "ajan sırra erişemez" denemez. Gerçek ajan koşusundan önce çözülmeli.
- **En küçük kanıt:** aşağıdaki dört okuma, yalnız adlarla; tek tablo.
- **Maliyet:** mimarın tek oturumu, tahmin 20 dk; kurucudan komut ya da sır taşıması istenmez; ücret yok.
- **Dur koşulu:** bir okumanın değeri de döndürmesi; yönetici ya da kimlik istemi; beklenmeyen bir kimlik deposu; adın kendisinin sır, hesap ya da topoloji bilgisi taşıdığından şüphe. Durulduğunda çıktı belgeye alınmaz, commit atılmaz.

## Hazır seçenekler (K-028)

Envanter için araç gerekmez: Windows'un kendi salt okunur okumaları yeter. Sır taraması (gitleaks) depo içeriği içindir ve A58'de ayrıca duruyor; bu planın konusu depo değil, makinenin ortamıdır. Sır deposu seçenekleri **sonraki** planın konusudur; burada seçilmez ve araştırılmaz.

## Kapsam ve kurallar

- **Yalnız ad ve varlık.** Hiçbir değer okunmaz, karşılaştırılmaz, uzunluğu ya da özeti alınmaz, ekrana ve dosyaya basılmaz. **Değer de döndüren çağrı hiç kullanılmaz:** ortamı toptan döküp sonradan gizlemek yoktur.
- **Okumalar (hepsi salt okunur, yönetici istemez; yapan mimar, kendi oturumunda):**
  1. Kalıcı kullanıcı ortamı: kullanıcı kayıt defterindeki ortam anahtarının yalnız **değer adları** (ad listesi veren çağrı; değer okuyan çağrı, `GetValue` dahil, yok).
  2. Kalıcı makine ortamı: aynı biçimde, makine anahtarının değer adları.
  3. Süreç ortamı (bu Code oturumu): yalnız adlar çıktıya alınır; kullanılan çağrı anahtar adlarını seçer, değerleri çıktıya hiç yazmaz.
  4. Depo içi tüketim: 1–3'te görülen ve aşağıda "yazılabilir" sayılan sabit adlar için, yalnız git'in izlediği `bridge/` ve `mobile/` kaynak dosyalarında metin araması. Sembolik bağ ve yeniden ayrıştırma noktası izlenmez. Çıktı yalnız **dosya adı ve gerekirse satır numarasıdır**; eşleşen satırın metni alınmaz. Tüketen kod kanıtlanamıyorsa "bilinmiyor" yazılır.
- **Hangi ad yazılır.** Ad deseni: token, key, secret, pass, cred, auth, proxy, oauth, api (büyük/küçük harf duyarsız). Belgeye adıyla yazılanlar yalnız güvenli olduğu doğrulanan, gerekli ve sınırlı adlardır: PoC-A belgesinde zaten kayıtlı sekiz ad ve herkesçe bilinen ürün değişkeni adları. Desene uyan **yeni ve bilinmeyen** adlar varsayılan olarak yalnız kategori ve sayıyla yazılır. Desene uymayan adlar yalnız sayıyla. Adın kendisi sır, hesap ya da topoloji bilgisi taşıyor görünüyorsa: dur.
- **Yok (ölçülmedi; "yok" sayılmaz):** Windows Kimlik Bilgisi Yöneticisi, tarayıcı ve uygulama oturum depoları, `.ssh`, `gh` ve `git` kimlik yardımcıları, kullanıcı profilindeki yapılandırma dosyaları. Bunlar okunmaz, listelenmez; belgede "ölçülmedi" diye adlandırılır.
- **Yok (eylem):** dış istek, ağ çağrısı, sistem ya da ortam değişikliği, köprü ya da ajan çalıştırma, uygulayıcı oturumu, yeni araç.
- **Gizlilik:** belgeye hesap adı, kullanıcı yolu, adres ve değer yazılmaz.

## Görevler

- [ ] Kurucunun mimar oturumundaki açık başlangıcı. Y-023'ün `origin/main`'deki satırı ve plan blobu yeniden okunur.
- [ ] Dört okuma; her biri için kullanılan çağrı biçimi belgeye yazılır (çağrının değer döndürmediği gösterilir).
- [ ] Tablo: ad ya da kategori | kalıcı kullanıcı | kalıcı makine | yalnız bu süreç | depoda tüketen dosya | sınıf (köprü, sağlayıcı, üçüncü taraf, araç).
- [ ] "Ölçülmedi" listesi.
- [ ] Belge: `docs/superpowers/reports/2026-11-29-sir-envanteri.md`; issue'ya tek yorum; PR. Denetçiden teslim incelemesi; PR'ı kurucu birleştirir.

## Kabul ölçütleri

- Belgede hiçbir değer, uzunluk, özet, hesap adı, kullanıcı yolu, eşleşen kaynak satırı metni yok.
- Yazılan her ad için kapsam ve (varsa) tüketen dosya yazılı; `Bridge__Token` ve iki üçüncü taraf anahtarının kalıcı kapsamı doğrulanmış ya da "bulunamadı" yazılmış.
- Ortam, kayıt defteri ve depo dışındaki hiçbir dosya değişmedi; yazılan tek dosya izinli rapor belgesidir.
- Sonuç bölümü yalnız bulguyu ve sonraki kararın seçeneklerini adlandırır; karar vermez.
