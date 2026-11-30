# TESLİM-1: doğrulamada derleme kanıtı (köprü)

Sınıf: `risk:orta` (kalite kapısı sıkılaşır; gevşeyen bir denetim yok). Yetki: `YETKILER.md` Y-027. Uygulayan: **Codex (Codex Cloud)**, tek görev. Dal: Codex'in açtığı `is/<no>-teslim-1`. Rapor: `docs/superpowers/reports/2026-11-30-teslim-1-derleme-kaniti-rapor.md`, PR içinde.

## Beş satır

- **Sonuç:** Köprünün doğrulama aşaması testlerden sonra ürünü derler: `flutter build apk --debug`. Derlenmeyen iş doğrulamayı geçemez ve bugünkü gibi düzeltme turuyla geliştiriciye döner. Doğrulama raporunda derleme adımı da yer alır.
- **Neden:** K-044 sıra (1), ana akışın "teslim" adımı. Bugün doğrulama yalnız `flutter pub get`, `flutter analyze` ve `flutter test` koşuyor (`Verifier.Commands`); ürün hiçbir aşamada derlenmiyor. "Birleşti" denen projenin çalışır bir uygulamaya dönüştüğüne dair kanıt yok. Denetçi sıradaki işin teslim ya da doğrulama eksiği olmasını istedi (PR #148).
- **Hazır çözüm:** Flutter'ın kendi derleme komutu, mevcut doğrulayıcının adım düzeniyle. Yeni paket, yeni uç ya da yeni aşama yok.
- **Maliyet:** Codex'te tek görev, tahmin 20–30 dk. Kurucu yükü: görevi başlatmak. Gerçek köprüde etkisi: doğrulama madde başına 1–3 dk uzar. Bilgisayarda Android SDK gerekir; 30 Kasım'da `flutter build apk --debug` bu makinede geçti.
- **Kapsam dışı:** APK'yı telefona taşımak ve kurmak. Ajanın yazdığı kodu kurucunun telefonunda çalıştırmak ayrı bir güvenlik kararıdır (K-024, N1); bu iş yalnız derlenebilirliği kanıtlar.

## Sözleşme

1. `Verifier.Commands` sonuna dördüncü adım: `("flutter", ["build", "apk", "--debug"])`. Adımlar sırayla koşar; öncekilerden biri düşerse derleme koşmaz (bugünkü kural). Zaman sınırı öteki adımlarla aynıdır (`StepTimeout`, 10 dk).
2. Derleme adımı için yeni bir başarı ölçütü yoktur: çıkış 0 ise geçer. `flutter test` özet denetimi (F0-5) yalnız test adımında kalır, değişmez.
3. Derleme düşerse rapor ve iş bugünkü genel yoldan geçer: `VerifyFailedPrefix` + komut + çıktının sonu; maddeli işte `QualityVerdict(false, …, Fixable: true)`. `JobWorker` değişmez.
4. `bridge/README.md`'deki `verify` satırı ve doğrulama metni dört komutu söyleyecek biçimde güncellenir. Derlemenin Android SDK gerektirdiği ve çıktının proje klasöründe `build/` altında kaldığı (köprünün onu taşımadığı, silmediği) yazılır.
5. Rol dosyaları, `QualityGate`, `JobWorker`, API, şema ve telefon değişmez.

## Kapsam

Değişir: `bridge/src/FounderOs.Bridge/Application/Verifier.cs` (yalnız `Commands` ve gerekirse belge yorumu), `bridge/README.md` (yalnız doğrulama satırları), `bridge/tests/FounderOs.Bridge.Tests/**` (yeni ya da güncellenen doğrulayıcı testleri), rapor.

Dokunulmaz: `bridge/src/**` içindeki öteki dosyalar, `bridge/roles/**`, `bridge/AGENTS.md`, `mobile/**`, `src/**`, paket ve kilit dosyaları, `global.json`, yönetim belgeleri.

## Görevler

- [ ] **Görev 1, doğrulayıcı (sözleşme 1–3):** testler önce, `VerifierTests` (sahte komut çalıştırıcıyla). (a) Dört adım bu sırayla koşar. (b) Test geçer, derleme düşerse rapor başarısız, son adım derleme ve çıktı rapora girer. (c) Test düşerse derleme koşmaz. (d) Derleme zaman aşımına uğrarsa çıkış -1 ve rapor başarısız. (e) `pubspec.yaml` yoksa hiçbir adım koşmaz (bugünkü gibi). `JobWorkerTests` içinde doğrulama sırasına bağlı testler varsa yalnız beklenen komut listesi güncellenir; davranış testleri değişmez. Maddeli işte derleme düşünce `VerifyFix` açıldığını gösteren bir test eklenir.
- [ ] **Görev 2, belge (sözleşme 4):** `bridge/README.md`.
- [ ] **Görev 3, teslim:** `bridge` klasöründe `dotnet restore --locked-mode`, `dotnet build -warnaserror`, `dotnet format --verify-no-changes`, `dotnet test FounderOs.Bridge.sln` (Linux: 0 başarısız, 3 görünür atlama). Test sayısı önce ve sonra rapora. Gerçek `flutter` koşulmadığını rapora yaz. PR aç. `main`'e push etme, issue ya da PR yorumu yazma.

## Global Constraints

Kök `AGENTS.md` ve `bridge/AGENTS.md`. Köprü çalıştırılmaz, gerçek koşu yok, `flutter` koşulmaz. Yeni paket yok. En çok bir düzeltme turu. Sözleşmeyle kod çelişirse tahminle ilerleme: rapora "takıldı" yaz ve dur.

## Kabul

Mimar farkı okur, `dotnet test`'i Windows'ta kendi kopyasında koşar. `risk:orta`: aynı SHA için denetçinin ACCEPT'i de aranır. Birleştirme Y-027 şart 6. Gerçek derlemenin köprüde gözlenmesi, birleşmeden sonra kurucu başındayken sentetik projeyle (K-024).
