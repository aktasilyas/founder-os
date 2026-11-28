# P-B: CI kota ve ücret özeti, F0-3 için hazır seçenekler

28 Kasım 2026. Yazan: CTO. Yetki: Y-005 (salt okunur araştırma ve belge). Dayanak: K-028 (önce hazır çözüm), K-031 (paralel paket), KOORD-1 yorum 7244583225. Dayanak `main`: `31d26fa`.

Bu belge karar değildir ve yetki doğurmaz. F0-3 planının "Hazır seçenekler" bölümünün girdisidir. Değerler 28 Kasım 2026'da resmi belgelerden okundu; kaynaklar sonda. Doğrulanamayanlar öyle yazıldı.

## Depodaki bugünkü durum (kendim baktım)

- Köprü projeleri `net8.0` hedefliyor; F0-3 hedefi `net10.0`. Makinede kurulu SDK 9.0.x. `global.json` yok.
- NuGet kilit dosyası (`packages.lock.json`) yok. Mobilde `pubspec.lock` depoda.
- `.github/workflows` yok (CI yok). `main` korumasız. Depo özel, kişisel hesapta.
- Köprünün kalite komutları: `dotnet format --verify-no-changes`, `dotnet build -warnaserror`, `dotnet test`.
- Doğrulanmadı, F0-3 planında teyit edilecek: .NET 8 ve .NET 9'un destek süresinin Kasım 2026'da bittiği (Microsoft destek takvimi). Doğruysa köprü bugün desteklenmeyen çalışma zamanındadır ve F0-3'ün ilk maddesi ertelenemez.

## 1. CI: kota ve ücret (GitHub Actions, özel depo, kişisel hesap)

| Kalem | Free | Pro |
|---|---|---|
| Aylık dahil kullanım | 12 $ (Linux'ta yaklaşık 2000 dk) | 18 $ (yaklaşık 3000 dk) |
| Artifact depolama | 500 MB | 1 GB |
| Önbellek | 10 GB / depo | 10 GB / depo |
| Dal koruması (özel depoda) | **Yok** | Var (protected branches) |

- Dakika fiyatı (2 çekirdek): Linux 0,006 $, Windows 0,010 $, macOS 0,062 $. Her iş dakikaya yukarı yuvarlanır. 1 Ocak 2026'da fiyatlar düştü.
- Kota dolunca: ödeme yöntemi yoksa işler durur, fatura çıkmaz. **Ödeme yöntemi eklenmediği sürece tavan fiilen 0 $'dır.**
- Kendi makinede koşucu (self-hosted): bugün ücretsiz; 0,002 $/dk ücret duyurulup ertelendi, yeni tarih yok. İşler arası yalıtım yok; kurucunun makinesinde koşarsa F0-2b'nin çözmeye çalıştığı sorunun aynısını (ajan kodu, kurucu hesabı) CI yoluyla geri getirir. **Önerilmez.**
- Kaba hesap: köprü (format, derleme, 881 test) ve mobil (1160 test) Linux'ta PR başına iki iş, toplam tahminen 6–10 dk. Günde 15 PR'lık en yoğun günde (28 Kasım) 150 dk; ayda 2000 dk'lık Free kotası yeter. Tahmindir, ölçülmedi; ilk hafta gerçek süre okunur.
- Sınır: Free planda özel depoda zorunlu durum denetimi yok. CI kırmızıyken birleştirmeyi araç engellemez; kural olarak kalır. Pro'da protected branches var; ruleset ve zorunlu denetimin Pro'da çalıştığı belgelerde çelişkili, canlı hesapta denenmeden varsayılmaz.

**Öneri.** GitHub'ın barındırdığı Linux koşucusu, ödeme yöntemi eklemeden, iki iş (köprü, mobil). Ücret 0 $. Bu "depoda CI yok" varsayımını (revizyon kararları, F0-3 satırı) değiştirir; F0-3 planında kurucu onayıyla girer. CI, köprünün yerel kalite komutlarının yerini almaz: gözetimsiz kapı yerel denetime dayanır, CI ikinci gözdür.

## 2. F0-3 hazır seçenekler

### Kilitli bağımlılık

| Alan | Hazır çözüm | Not |
|---|---|---|
| .NET | SDK'nın kendi özelliği: `RestorePackagesWithLockFile=true`, denetimde `dotnet restore --locked-mode` | Yeni paket yok. SDK sürümü kilidi bozabildiği için `global.json` ile SDK sabitlenir |
| Flutter | `pubspec.lock` zaten depoda; `dart pub get --enforce-lockfile` | Flutter sarmalayıcısında aynı bayrak doğrulanmadı; planda bir komutla denenir |

### Zafiyet denetimi

| Seçenek | Lisans, maliyet | Değerlendirme |
|---|---|---|
| **NuGetAudit** (SDK içinde) | Ücretsiz, yerleşik | `net10.0`'da varsayılan kip `all` (geçişli paketler dahil). NU1901–NU1904 uyarıları `-warnaserror` ile derlemeyi kendiliğinden düşürür: F0-3 kabul ölçütü ("zafiyetli paket derlemeyi düşürür") ek kod olmadan karşılanır. Veri restore sırasında nuget.org'dan gelir (ağ ister) |
| **Dependabot uyarıları** | Bütün planlarda ücretsiz | NuGet ve pub destekli. Ayar açmak yeter; uyarı verir, engellemez |
| **osv-scanner** (Google) | Apache-2.0 | `packages.lock.json` ve `pubspec.lock` okur, Windows ikilisi var, çevrimdışı veritabanı kipi var. Dart için resmi `pub audit` olmadığından mobil tarafın tek tutarlı seçeneği |

**Öneri.** .NET için NuGetAudit (sıfır ek araç). Mobil için osv-scanner. Dependabot uyarıları ikinci göz olarak açılır. Tasarım notu: Microsoft, yeni çıkan bir zafiyetin ilgisiz işi düşürmemesi için yalnız yüksek ve kritik düzeyi (NU1903, NU1904) hata yapmayı öneriyor; eşik F0-3 planında seçilir.

### Sır taraması

| Seçenek | Lisans | Durum | Değerlendirme |
|---|---|---|---|
| **gitleaks** | MIT | v8.30.1; "özellik tamam", yalnız güvenlik yaması alıyor | Olgun, tek ikili, Windows var, commit aralığı tarar (`--log-opts="A..B"`), ağ istemez. Yeni özellik gelmeyecek |
| **Betterleaks** | MIT | v1.10.1 (Kasım 2026), etkin geliştiriliyor | gitleaks yazarının halefi. Bir yaşından genç; "yerine geçer" iddiası ikincil kaynaklı |
| trufflehog | AGPL-3.0 | Etkin | Güçlü, ama doğrulama kipi sırrı dış servise dener (ağ); lisans daha kısıtlı |
| detect-secrets | Apache-2.0 | Bakım durumu doğrulanamadı | Commit aralığı taramaz; F0-5'in "farkta sır taraması" ihtiyacına uymaz |
| GitHub secret scanning | Ücretli (Secret Protection) | Kişisel hesaba satılıp satılmadığı doğrulanamadı | Özel depoda ücretsiz değil. Kapsam dışı (harcama) |

**Öneri.** gitleaks, sabit sürüm ve sağlama toplamıyla. Gerekçe: en olgun, ağsız, fark taraması F0-5'e de hizmet eder; kural dosyası biçimi Betterleaks ile ortak olduğu söylendiğinden çıkış maliyeti düşük (planda bir kuru denemeyle teyit edilir). Kendi tarayıcımızı yazmıyoruz.

### Çalışma zamanı

`net10.0`'a geçiş hazır bir araç değil, bir yükseltme işidir: SDK kurulumu (kurucunun makinesi), dört proje dosyası, test paketlerinin sürümü. `net10.0` ile NuGetAudit'in geçişli denetimi ve paket budaması varsayılan gelir.

## 3. F0-3 planına taşınacak açık noktalar

1. İkili araçların (gitleaks, osv-scanner) makineye nasıl geleceği: indirme, sürüm sabitleme, sağlama toplamı. Kurulumu kurucu yapar.
2. Ağsız koşu: NuGetAudit ve osv-scanner veri ister. Köprünün kalite komutu ağ yokken "denetlenemedi"yi geçti saymamalı (NU1900 hata olmalı).
3. Zafiyet eşiği: bütün düzeyler mi, yalnız yüksek ve kritik mi.
4. CI açılacak mı (kurucu kararı; ücret 0 $, ödeme yöntemi eklenmez) ve Free planda dal koruması olmadığı için Pro'ya geçiş istenir mi (harcama kararı; bugün önermiyorum).
5. .NET 8 destek bitiş tarihinin teyidi.

## Kaynaklar

- GitHub Actions faturalama ve koşucu fiyatları: docs.github.com/en/billing (about-billing-for-github-actions; reference/actions-runner-pricing); github.com/resources/insights/2026-pricing-changes-for-github-actions
- Planlar, dal koruması, ruleset: docs.github.com/en/get-started/learning-about-github/githubs-plans; .../managing-rulesets/about-rulesets
- GitHub güvenlik özellikleri ve Dependabot ekosistemleri: docs.github.com/en/code-security/getting-started/github-security-features; .../dependabot/ecosystems-supported-by-dependabot
- NuGet denetimi ve kilit dosyası: learn.microsoft.com/en-us/nuget/concepts/auditing-packages; .../consume-packages/package-references-in-project-files
- Dart: dart.dev/go/pub-security-advisories; dart.dev/tools/pub/cmd/pub-get
- Araçlar: github.com/gitleaks/gitleaks; github.com/betterleaks/betterleaks; github.com/trufflesecurity/trufflehog; github.com/Yelp/detect-secrets; github.com/google/osv-scanner
