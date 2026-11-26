# F0-1 köprü sertleştirme — rapor

Plan: `docs/superpowers/plans/2026-11-26-f0-1-kopru-sertlestirme.md` (r3). Issue #2. Dal: `f0-1/kopru-sertlestirme`.

## Durum
Sürüyor — Görev 1 bitti; sıradaki Görev 2.

## Kaldığı yer
- Son biten görev: Görev 1 (`docs(bridge): f0 spike`; SHA issue #2'deki ilerleme yorumunda).
- Sıradaki görev: Görev 2 (ortam izin listesi). Görev 2-5 kurucu başında olmadan yürüyebilir; Görev 6 yeniden kurucu başındayken.
- Yarım kalan iş: yok.

## Kapı denetimi (26 Kasım 2026)
- Issue #2 açık, etiket `durum:onayli`, `risk:guvenlik`.
- `git rev-parse origin/main:<plan>` = `b1a39f4555b470baf3e9d8f6d7bd27acae59bafd` (issue ile aynı).
- `728b6d5` `origin/main`'in atası.
- `git diff --quiet 4024ebe origin/main -- bridge/` başarılı.
- Issue'da başka uygulayıcı izi yok; çalışma ağacı temizdi.
- Yetki: `YETKILER.md` Y-004.

## Görev notları

### Görev 1
- Bulgular `bridge/spike/F0.md`, deneme konsolu `bridge/spike/F0Probe/`. Kurucu başındaydı (26 Kasım, bu oturumda "Başındayım, başla").
- Step 1: izin listesiyle `claude -p` yalıtım bayraklarıyla çıkış 0, `apiKeySource: "none"`, `success`. Eksik ad yok; `Allowed` listesine ekleme gerekmiyor.
- Step 2: `git`, `dart`, `flutter` sürüm komutları ve deneme projesinin geçici kopyasında `pub get`, `analyze`, `test` (96 test) çıkış 0. `cmd /c set` çıktısında `CANARY` 0, `PATH=` var.
- Step 3: kendini `KILL_ON_JOB_CLOSE` job'ına alma ve iç içe atama başarılı; `CREATE_BREAKAWAY_FROM_JOB` `ERROR_ACCESS_DENIED` ile reddedildi; `Stop-Process -Force` sonrası 5 sn içinde 6 süreçten (`cmd`, `ping`, `git`, torun `git`, `sh`, torun `ping`) 0 kaldı.
- Step 4: `core.hooksPath=NUL` ile `post-checkout` ve `post-commit` çalışmadı (kontrol koşusunda ikisi de çalışmıştı); `NUL` adlı dosya oluşmadı.
- Step 5: bilgisayardan `127.0.0.1` ve kendi tailnet adresi "eşit", telefondan "farklı". Görev 5'in beklentisi doğrulandı.
- Step 6 (yalnız kayıt): `--safe-mode` ile birlikte `--settings` içindeki `permissions.deny` çalışıyor, `PreToolUse` hook'u çalışmıyor; `--safe-mode` olmadan hook da çalışıyor.
- Step 7: exclude bloğunda olmayan yok sayılan kalıplar "Mimara sorular"da.
- Dur kuralı tetiklenmedi.

## Plandan sapmalar
- Dala F0-1'e ait olmayan üç commit düştü: `b2f4e94`, `3a51f4a`, `5864ccd` (K6 denemesi: `bridge/spike/K6.md`, `bridge/spike/samples/k6-*.jsonl`, K6 deneme raporu). Neden: aynı çalışma klasörünü paylaşan başka bir Code oturumu, dal `f0-1/kopru-sertlestirme` seçiliyken commit atıp push etti. Mimarın issue #2 yorumu ve kurucunun talimatıyla üçü `git revert` ile geri alındı (`303040d`, `d00cca9`, `33052d9`; force ve reset yok). Sonuç ağacı `a90818e` ile aynı. K6 çalışması `k6/deneme-2026-11-26` dalında (`5864ccd`) duruyor.
- Görev 1 deneme kipleri planın andığı `bridge/spike/Runner/` yerine ayrı bir projede: `bridge/spike/F0Probe/`. Neden: `Runner` K1'in tek dosyalık denemesi; ona kip eklemek K1 kaydını değiştirirdi. Çözüme (`FounderOs.Bridge.sln`) eklenmedi, ürün derlemesine ve testlere girmez.

## Sorunlar
- Çözülen (deneme düzeyi): Git Bash `/c` argümanını yola çevirdi (`cmd /c set` etkileşimli kabuk açtı); `MSYS_NO_PATHCONV=1` ile düzeldi. `Start-Process -ArgumentList` boşluklu git yolunu böldü ("C:\Program" bulunamadı); yol tırnaklanarak düzeldi. İkisi de deneme kabuğunun sorunu, köprüyü etkilemez.

## Ertelenen bulgular
Yok.

## İlyas'tan beklenen
- Görev 6 için yeniden bilgisayar başında olmak (sentetik proje, köprüyü öldürme, telefondan karar).

## Mimara sorular
- Görev 1 Step 7: `ProjectsRoot` projelerinde Görev 4 exclude bloğunda olmayan yok sayılan kalıplar var: `.dart_tool/`, `build/`, `.idea/`, `*.iml`, `GeneratedPluginRegistrant.{java,h,m}`, `android/gradlew`, `android/gradlew.bat`, `android/gradle/wrapper/gradle-wrapper.jar`. Hepsi sır değil ve projelerin kendi `.gitignore` dosyalarında yok sayılıyor. Plan bloğu birebir verdiği için ekleme yapmıyorum. Eklenmeli mi, yoksa blok yalnız sırlar ve makineye özgü dosyalar için mi kalsın?
- Görev 1 Step 6: `--safe-mode` altında `--settings` ile `deny` kuralı çalışıyor, hook çalışmıyor. F0-2 tasarımı için kayıt.
