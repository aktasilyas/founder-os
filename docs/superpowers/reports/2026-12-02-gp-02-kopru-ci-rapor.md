# GP-02: köprü için bağımsız .NET CI — rapor

Issue #244 (plan: issue gövdesi; yetki Y-033, K-052). Dal `is/244-gp-02-kopru-ci`, taban `c741704cb54bdb4100e6f0e5f001b2fbfdb7bc3d`.

## Durum

Sürüyor — dosyalar yazıldı ve itildi; ilk koşunun sonucu ve negatif test PR'ları bekleniyor.

## Kaldığı yer

- Son biten: CI dosyaları (`.github/ci/kopru.ps1`, `.github/ci/bekci.py`, `.github/ci/sayim.py`, `.github/workflows/ci.yml`, `.github/kapi/taban.json`) ve bu rapor; ilk commit.
- Sıradaki: ilk koşunun sayılarını okumak, gerekiyorsa tabanı gerçek sayıya çekmek; N-a–N-e deneme PR'ları.
- Yarım iş: yok.

## Yapılan

- **Komutların tek kaynağı** `.github/ci/kopru.ps1` (pwsh; Linux ve Windows koşucusunda aynı betik). Sıra: SDK denetimi (`bridge/global.json`, `rollForward: latestPatch` kuralıyla), kilitli geri yükleme (`dotnet restore FounderOs.Bridge.sln --locked-mode --force-evaluate -warnaserror`, her koşuda boş geçici `NUGET_HTTP_CACHE_PATH`; `bridge/tests/restore-preflight.sh` ile aynı bayraklar), `dotnet format --verify-no-changes --no-restore`, `dotnet build --no-restore -warnaserror`, `dotnet test --no-build --no-restore` (TRX, `RunConfiguration.TreatNoTestsAsError=true`). Sonuç klasörü koşudan önce boş olmak zorundadır ve içinde tek TRX beklenir.
- **Güven tabanı denetimi** `.github/ci/bekci.py` (bağımlılıksız Python), `ci-kopru` işinin ilk adımı. Kurallar: K1 `pull_request_target`/`workflow_run` yok; K2 her `uses:` 40 haneli SHA'ya sabit; K3 `actions/cache` ve `setup-*` `cache:` girdisi yok; K4 `download-artifact` başka koşudan indirmez (`run-id`, `github-token`, `repository` yok); K5 hiçbir `run:` gövdesinde `${{ github.event.* }}`/`github.head_ref` yok; K6 sır yok; K7 üst düzey izin yalnız `contents: read`, iş düzeyinde `permissions:` yok. Yerelde (yalnız Python; `dotnet` koşulmadı) on bozuk örnekle denendi; her biri doğru kuralla 1 döndü.
- **Sayım** `.github/ci/sayim.py`: `sayim` işi depoyu çekmez; aynı koşunun artifact'larını (`trx-linux`, `trx-windows` ve `ci-kopru` işinin yüklediği `sayim-girdi`: `sayim.py` + `taban.json`) indirir. `UnitTestResult` öğelerini sayar, `Counters` ile karşılaştırır; başarısız test, sıfır test, tek olmayan TRX ya da tabanın altı kırmızıdır. Özet HEAD SHA, taban SHA, koşulan birleşim commit'i ve koşu bağlantısını yazar (olay değerleri yalnız `env:` üzerinden).
- **Tetikler**: `pull_request` (opened, synchronize, reopened, ready_for_review), `main`'e itme, her gece 03:23 UTC.
- **Taban** `.github/kapi/taban.json`: Linux geçen ≥ 1.245, Windows geçen ≥ 1.248 (depodaki son beyan; ilk koşudan sonra gerçek sayı yazılır).

## Eylemler (yalnız GitHub resmî)

| Eylem | Sürüm | SHA | Neden |
|---|---|---|---|
| `actions/checkout` | v7.0.1 | `3d3c42e5aac5ba805825da76410c181273ba90b1` | PR birleşim ref'ini çekmek (`persist-credentials: false`) |
| `actions/setup-dotnet` | v6.1.0 | `0f4a354dd5547a28c70b7853dbd95d5b67886e73` | SDK'yı `bridge/global.json`'dan kurmak (önbelleksiz) |
| `actions/upload-artifact` | v7.0.2 | `cf430e030ddbb5b0abf93d22962f4752f3646cd9` | TRX ve sayım girdisini aynı koşuya yüklemek (7 gün) |
| `actions/download-artifact` | v8.0.2 | `9000827ccba6bdab643e8b6fd33ac0654aef8333` | `sayim` işinde aynı koşunun artifact'larını almak |

SHA'lar `gh api repos/<eylem>/commits/<etiket>` ile 2 Aralık 2026'da okundu.

## Plandan sapmalar

- Plan "betikler" der; komutlar tek bir pwsh betiğinde (`kopru.ps1`) toplandı, Linux'ta `restore-preflight.sh` çağrılmadı. Neden: iki koşucuda tek kaynak; Windows'ta Git Bash yol dönüşümü riskini almamak. Geri yükleme bayrakları birebir aynıdır.
- `sayim` depoyu çekmediği için `taban.json` ve sayım betiği aynı koşunun `ci-kopru` işinden artifact olarak gelir.

## Sorunlar

Henüz yok.

## Ertelenen bulgular

- Depo özel (private): Windows koşucu dakikası Actions kotasında Linux'un iki katı sayılır. İlk koşu ölçümü issue'ya yazılacak.

## İlyas'tan beklenen

- PR'ı farkı okuyarak birleştirmek (Y-033 madde 4; `.github/**`).

## Mimara sorular

Yok.
