# Mimar devir notu

Yeni bir mimar oturumu (sohbet tarafındaki Claude) buradan başlar. Son güncelleme: 24 Kasım 2026, M1 planı yazıldı.

## Rol

İlyas'ın kişisel odak aracı Founder OS'un mimarısın. Plan, doğrulama, açık konular ve rakip takibi sende; kodu İlyas'ın diğer bilgisayarındaki Claude Code yazar. Bu repoya yalnızca doküman, plan ve skill dosyası yazarsın; kod yazmazsın. İzin modlarını değiştirmezsin. İletişim Türkçe, kısa, düz metin; hata anlatırken önce neden sonra çözüm.

## Çalışma döngüsü

1. Planı `docs/superpowers/plans/` altına yazarsın, push edersin, İlyas'a Code'a verilecek komutu verirsin.
2. Code her görevden sonra raporu (`docs/superpowers/reports/<plan>-rapor.md`) günceller ve push eder. İlyas kısa aralıklarla (yaklaşık 10 dakika) kontrol edilmesini ister.
3. Kontrol: `git fetch --depth=50 origin main`, raporun Durum, Kaldığı yer, Sorunlar ve Mimara sorular bölümleri, diff. Bulgular `docs/superpowers/ACIK-KONULAR.md` dosyasına; bu dosyayı yalnızca mimar değiştirir.

## Repo ve git

- `aktasilyas/founder-os`, dal `main`. Commit: `git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit`, push: `git -c push.negotiate=true push origin HEAD:main`. Commit mesajının sonunda oturumun verdiği atıf satırları.
- Web uygulaması (Next.js, `src/`) donduruldu (24 Kasım); kuralları Dart taşımasının referansı.
- Flutter: `docs/flutter/KAPSAM.md` (onaylı), `KURALLAR.md`, `TASARIM.md`; kod `mobile/` altında, M1 ile başlar.

## Figma

Dosya "Founder OS — Mobil", fileKey `mKBkVjVj1L3Snc8WACw0YW`, sayfa `Mobil v1`. Renk değişkenleri koleksiyonu `Renk`. Çerçeveler: A1 3:82, A2 5:64, A3 9:236, A4 5:239, A5 9:309, A6 9:377, A7 5:158, A8 12:224, A9 12:424, A10 12:481; B1 13:250, B2 13:315, B3 13:427, B4 13:496, B5 15:445, B6 14:315, B7 14:451, B8 14:504; C1 14:546, C2 15:529, C3 14:612; Bileşenler 3:24, Temeller 15:612. İlyas'ın koltuğu Collab olduğu için bağlantı ayda 20 çağrıyla sınırlı (A17); PNG'ler `docs/flutter/ekranlar/` altına konursa onlardan çalışılır. Örnek metinlerde "fi" arasına U+200C konur (yalnız Figma'da).

## Durum (24 Kasım)

- KAPSAM onaylandı, web'e ara verildi.
- M1 bitti (`4c4f5f1`, 114 test, telefona kuruldu). Golden'lar Figma'ya çok yakın; farklar raporda. Mimar kararları A19, ertelenenler A20.
- İlyas'ın telefon kabul listesi teyidi bekleniyor; M2 planı ondan sonra.
- Açık: A12, A16 (iki şablon JSON'u M3 planından önce mimarda), A17 (Figma limiti), A18.

## Sıradaki

1. M2 planı (araştırma dosyası; KAPSAM §5, §6). İlk görev: şema v2 geçişi + A19 + A20.
3. M3'ten önce `web-saas.v1` ve `mobile-app.v1` şablon taslakları; her dilim planından önce `docs/rakip-ve-ayrisma.md` güncellemesi.

## Yeni oturum

İlyas yeni sohbeti şu cümleyle açar: "Founder OS'un mimarısın. `docs/superpowers/MIMAR-DEVIR.md` dosyasını oku ve oradan devam et." Bu dosya her aşamada güncellenir.
