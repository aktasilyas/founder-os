# MC-1a rapor: Bugün ekranında görünürlük ölçümü

Plan: `docs/superpowers/plans/2026-12-01-mc-1a-bugun-gorunurluk-olcumu.md` (blob `0b898f1`). Issue #202. Dal `is/202-mc-1a`, taban `main@a6f42ad`. Taslak PR #229.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar incelemesi ve denetçi ACCEPT'i dahil).

## Kaldığı yer

- Son biten görev: Görev 3 (teslim denetimleri). Görev 1 `a35b60b`; Görev 2 ve 3 bu raporu taşıyan commit.
- Sıradaki görev: yok.
- Yarım iş: yok.

## Ölçüm tablosu

Sonuçlar testi koşarak belirlendi. Test dosyası: `mobile/test/presentation/today/mission_control_visibility_test.dart`. "(bulgu)" testlerinde düzeltme diliminde beklentisi çevrilecek satırlar `BULGU:` yorumuyla işaretli.

| # | Vaka | Sonuç | Kanıt (test adı) | Eksikse kullanıcıya etkisi |
|---|---|---|---|---|
| G1 | Gerçek durum: `working`, `awaitingDecision`, `failed` | var | `G1 gerçek durum working, awaitingDecision ve failed: …`: üç fazın durum başlığı ayrı (`nowWorking(Geliştirici)`, `officeAwaiting(Şef)`, `officeStuck`) | — |
| G1 | Gerçek durum: `stopped`, `merged` | **eksik** | `G1 gerçek durum stopped ve merged (bulgu): …`: ikisi de `officeIdle` / `officeIdleHint`; projesiz ekranla aynı; proje adı ekranda yok | Durdurulmuş ya da birleşmiş (bitmiş) proje Bugün'de "Ekip boşta" görünür; bitti mi, durdu mu, hiç proje yok mu ayırt edilmez |
| G2 | Son olay metni | var | `G2 son olay …`: alt yazı odak projenin son araç olayından ("Not Defteri · testleri çalıştırıyor") | — |
| G2 | Son olay zamanı (`lastEventAt`) | **eksik** | aynı test: `agoText` ("7 dk önce") ekranda yok | Kullanıcı son olayın ne zaman olduğunu görmez; takılmış ama `working` kalmış koşu ile canlı koşu ayırt edilmez |
| G3 | Duruş: aynı aşamada köprünün iptal olayı, yoklama süresi dolmadan | **eksik** | `G3 duruş …`: olaydan sonra 1 sn içinde `listCalls` ve `getCalls` artmaz; başlık `nowWorking(Geliştirici)` kalır | İptalden sonra en çok 15 sn ekran "Geliştirici çalışıyor" der |
| G3 | Duruş: yoklama süresi dolunca | var (kısmi) | aynı test: 15 sn sonra yeniden okuma olur, başlık `officeStuck`, alt yazı yalnız proje adı | — |
| G3 | İptalin ayırt edilmesi | **eksik** | aynı test: "iptal" geçen metin yok; iptal edilen koşu düşen koşuyla aynı ("Ekip takıldı") | Kullanıcı kendi iptal ettiği koşuyu hata sanabilir; neden durduğu görünmez |
| G4 | Bayatlık: yüklü ofis korunur | var | `G4 bayatlık …`: arka plan okuması `Unreachable` döner; ofis kartı, durum satırı ve akış korunur, hata iletisi çıkmaz | — |
| G4 | Bayatlık göstergesi | **eksik** | aynı test: ekrandaki bütün metinler okumadan önceki hâliyle birebir aynı | Köprüye ulaşılamadığında ekran güncelmiş gibi durur; kullanıcı eski veriye bakıyor olduğunu bilmez |
| G5 | Kullanım | **eksik** | `G5 kullanım …`: odak ayrıntısı gerçek `usage` DTO'suyla dolu (`TeamUsageReport`); ekran metinleri `usage` yokkenkiyle aynı; maliyet ("4,10"), jeton (`tokenText`, 1.250.000) ve "Harcama" metni yok | Harcama yalnız proje ayrıntısı → Harcama yolundan görülür; Bugün'de görünmez |
| P1 | Pozitif kontrol | var | `P1 pozitif kontrol …`: durum satırı, aktif proje kartı, akış açık, uyarı yok | — |

Özet: altı vakanın üçü (G1 kısmi, G4 kısmi, P1) bugün karşılanıyor; açık eksikler G1 terminal fazlar, G2 zaman, G3 erken yeniden okuma ve iptal ayrımı, G4 bayatlık göstergesi, G5 kullanım. Yeşil "(bulgu)" testleri görünürlük kabulü değildir; her biri takip işidir.

## Mutasyon ön denemesi (uygulayıcının kendi kopyası, geri alındı)

Plandaki üç mutasyon `lib/` üzerinde geçici olarak denendi, her biri `git checkout -- <dosya>` ile geri alındı; farkta `lib/` yok.

| Mutasyon | Sonuç |
|---|---|
| (a) `TodayNotifier._onEvent` her `status` olayında yeniden okur | G3 kırmızı |
| (b) `_fail` arka plan hatasında durumu siler | G4 kırmızı |
| (c) durum satırı başlığı sabit metin | G1'in iki testi kırmızı |

Mimarın kendi koşusu kabulün parçasıdır; bu tablo onun yerine geçmez.

## Teslim denetimleri (Görev 3)

`mobile/` içinde:

- `dart format --set-exit-if-changed lib test`: yeşil (291 dosya, 0 değişti)
- `flutter analyze`: yeşil ("No issues found!")
- `flutter test`: yeşil ("All tests passed!")
- Test sayısı: önce 2389, sonra 2396 (+7).

Mock ile gerçek sınırı: ölçüm sahte köprüyle (`FakeTeamGateway`) yapıldı; canlı köprüde görünürlük gerçek entegrasyon kapısıdır.

## Plandan sapmalar

Yok. `mobile/test/support/fake_team.dart` değişmedi (gerekmedi).

## Sorunlar

Yok.

## Ertelenen bulgular

- G2 notu: alt yazı yalnız araç (`tool`) olaylarını yansıtır (`latestToolEvent`); son olay `status` ya da `message` ise alt yazı aşama adına düşer. Bu ölçümde ayrıca sınanmadı.
- G3 notu: iptal edilen koşuda alt yazı yalnız proje adıdır (`_error` son işin `error` alanını okur; iptalde boş).

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
