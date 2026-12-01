# MC-1a: Bugün ekranında görünürlük ölçümü (yalnız test)

| | |
|---|---|
| Sınıf | `risk:orta`; **kritik** (duruş görünürlüğü vakası içerir; program §3: duruş yüzeyi kritik kalır). Yalnız test yazar; plan ve teslimde aynı SHA için denetçi ACCEPT'i gerekir |
| Yetki | `YETKILER.md` Y-017; başlatma Y-011 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si; dal `is/202-mc-1a` |
| Rapor | `docs/superpowers/reports/2026-12-01-mc-1a-bugun-gorunurluk-olcumu-rapor.md` |
| Program | AUTONOMY-READY spec §4 "Görünürlük": Mission Control gerçek durumu, son olayı, duruşu ve kullanımı gösteriyor; program §3 (#202) |

## Beş satır

- **Sonuç:** Bugün ekranının spec §4'teki dört şeyi (gerçek durum, son olay, duruş, kullanım) bugün ne kadar gösterdiği testle ölçülür. Eksikler bulgu listesi olur.
- **Kural:** Ürün kodu değişmez. Eksik çıkan vaka kırmızı bırakılmaz ve `skip` edilmez: bugünkü davranışı ölçen yeşil test olarak yazılır, adında "(bulgu)" geçer ve raporda eksik olarak listelenir (K7-T1 K5 kalıbı; `mobile/AGENTS.md` §4.6 ve O11).
- **Neden:** Mission Control için çizilmiş ekran yok (`docs/flutter/D-EKRANLAR.md` D1 yalnız bugünkü Bugün ekranını tarif eder). Neyin eksik olduğu ölçülmeden tasarım ve düzeltme dilimi yazılamaz.
- **En küçük kanıt:** aşağıdaki G1–G5 ve P1; her "(bulgu)" testi düzeltme diliminde beklentisi çevrilecek tek satırı taşır.
- **Kapsam dışı:** yeni köprü sözleşmesi, yeni ekran ya da metin, proje ayrıntısı ekranı, gerçek köprü ve cihaz.

Yeni yetenek yazılmadığı için "Hazır seçenekler" bölümü yoktur (K-028: ölçüm ve bakım işi).

## Üretici kaynakları (`main@7c76e78`)

| Olgu | Kaynak |
|---|---|
| Bugün durumu: projeler, odak, ayrıntılar, olaylar, hedefler, özet; 15 sn'de bir yoklama | `mobile/lib/presentation/today/today_notifier.dart` (`TodayState`, `_loadOnce`) |
| Olayda yeniden okuma: aşama değişimi; `gate`, `result`, `error`; ya da `merge` aşamasındaki köprü `status` olayı | aynı dosya, olay işleyicisi. Proje ayrıntısındaki eş koşul DUR-T1b ile genişledi (#218); burada genişlemedi |
| Arka plan yoklaması geçici hatada yüklü durumu sessizce korur; bağlantı alanı yok | aynı dosya, `_fail` |
| İptal olayı: köprü, `status`, aynı aşama, "Koşu iptal edildi." | `bridge/src/FounderOs.Bridge/Application/JobWorker.cs` (`MoveAsync`) |
| Kullanım yalnız proje ayrıntısında taşınır (`TeamProject.usage`); özet listesinde yok; ayrı uç yok | `mobile/lib/domain/team/usage.dart`, `team_project.dart`; köprü `Contracts.cs` |
| Son etkinlik alanları özet listesinde var (`lastActivity`, `lastEventAt`) | `mobile/lib/domain/team/team_project.dart` |
| Sahte köprü: `projects`, `details`, `history`, `emit`, `listFailure`, sayaçlar | `mobile/test/support/fake_team.dart` |

## Vakalar

Widget testleri, `AppHarness` ve `FakeTeamGateway` ile; fikstür değerleri üretici tablosuna uyar (iptal edilen iş `cancelled`, proje fazı `failed`).

| # | Vaka | Ölçülen |
|---|---|---|
| G1 | Gerçek durum: odak proje sırayla `working`, `awaitingDecision`, `failed`, `stopped`, `merged` | Her fazda Bugün ekranında o faza özgü durum metni görünüyor mu; iki faz aynı metne düşüyor mu |
| G2 | Son olay: odak projenin son olayı ve `lastEventAt` değeri | Bugün ekranında son olayın metni ve zamanı görünüyor mu |
| G3 | Duruş: iş koşarken köprünün aynı aşamadaki iptal olayı gelir; sahte köprü artık iptal edilmiş durumu döner | Yoklama süresi dolmadan yeniden okuma oluyor mu (`listCalls` ya da `getCalls` artışı) ve ekran iptali gösteriyor mu; ayrıca yoklama süresi dolunca gösteriyor mu |
| G4 | Bayatlık: ekran yüklü; sonraki arka plan okuması `Unreachable` döner | Ekranda verinin güncel olmayabileceğini söyleyen bir gösterge var mı; yüklü ofis korunuyor mu |
| G5 | Kullanım: odak projenin `usage` değeri dolu | Bugün ekranında kullanım (jeton ya da maliyet) ya da harcama ekranına giden görünür bir bağlantı var mı |
| P1 | Pozitif kontrol: sağlıklı köprü, koşan iş | Durum satırı ve aktif proje kartı görünür; uyarı yok |

Her vakada sonuç ikiden biridir: **var** (beklenen davranışı sınayan test) ya da **eksik** (bugünkü davranışı sınayan "(bulgu)" testi). Uygulayıcı hangisi olduğunu koda bakarak değil, testi koşarak belirler ve raporda tabloya yazar: vaka, sonuç, kanıt satırı, eksikse kullanıcıya etkisi.

## Yazma kapsamı

- Yeni dosya: `mobile/test/presentation/today/mission_control_visibility_test.dart`.
- Gerekirse `mobile/test/support/fake_team.dart`, yalnız ekleme.
- Rapor dosyası.
- **Dokunulmaz:** `mobile/lib/**`, var olan testler, `bridge/**`, `pubspec.yaml`.

## Görevler

1. G1, G2, P1.
2. G3, G4, G5.
3. Teslim denetimleri: `mobile/` içinde `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`. Test sayısı önce (2389) ve sonra yazılır; tamamı yeşil.

## Sonraki adım (bu planın işi değil)

Bulgu listesi mimara gelir. Davranış düzeltmeleri (örnek: G3 için DUR-T1b'nin eş koşulu) ayrı planla; yeni gösterim isteyenler (örnek: G4, G5) önce tasarım kararıyla ilerler. Bu plan birleşince hiçbiri kendiliğinden başlamaz.

## Kabul

- Altı vakanın hepsi var; her biri "var" ya da "eksik" olarak raporda; "(bulgu)" testleri bugünkü davranışı gerçekten sınıyor (boş geçen test yok).
- Farkta yalnız izinli dosyalar; tam paket yeşil.
- Mimar kendi kopyasında koşar ve en az şu mutasyonları örnekler: (a) `TodayNotifier` köprünün her `status` olayında yeniden okursa G3'ün ilk yarısı sonuç değiştirir; (b) `_fail` arka plan hatasında durumu silerse G4 kırmızı; (c) durum satırı metni sabitlenirse G1 kırmızı.
- İşletim kanıtı satırları mimar ACCEPT yorumunda. Mock ile gerçek sınırı: sahte köprü; canlı köprüde görünürlük gerçek entegrasyon kapısıdır.
- Denetçi aynı SHA için ACCEPT veriyor.
