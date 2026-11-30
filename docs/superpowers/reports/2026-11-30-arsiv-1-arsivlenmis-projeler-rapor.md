# ARŞİV-1 telefonda arşivlenmiş projeler raporu

Issue #158. Plan: `docs/superpowers/plans/2026-11-30-arsiv-1-arsivlenmis-projeler.md` (blob `4690f9e`, taban `6d22745`). Dal: `is/158-arsiv-1`.

## Durum

Sürüyor.

## Kaldığı yer

Görev 1 (`790fd5c`) ve Görev 2 bitti. Sıradaki: Görev 3 (teslim denetimleri, APK).

## Görev 1 — ağ geçidi

- `TeamGateway.listArchivedProjects()`; `HttpTeamGateway` `GET /api/projects?archived=true` ister, `decodeProjectList` ile çözer, hata yolu `listProjects` ile aynı (`_call`).
- `FakeTeamGateway`: `archivedProjects`, `archivedFailure`, `archivedCalls`.
- Testler (`test/data/team/http_team_gateway_test.dart`, grup `arşiv listesi (ARSIV-1)`, 6 test): adres ve sorgu, `archivedAt` ve evre, köprü sırası (aynı oluşturma tarihi, farklı arşiv tarihi), boş liste, `archivedAt` boş, hata (401, ayarsız, erişilemez). Önce kırmızı (yöntem yok), sonra 73/73 yeşil.

## Görev 2 — ekran

- `archivedProjectsProvider` (autoDispose, yeniden deneme yok; `projectsProvider` gibi). Sıralama yok: köprünün sırası.
- `ArchivedProjectsScreen` (`/projeler/arsiv`, kök navigator'da, `karara-baglanan` kalıbı): `ScreenHeader`, satır başına ad, fikrin ilk satırı (en çok 2 satır), `Kaldırıldı: <tarih>` (`shortDate`; `archivedAt` boşsa satır yok), `Son evre: <evre>` (`stageName`). Satır dokunulamaz. Boş: tek satır. Hata: `LoadFailure` (kod `projects-archive`), "Yenile" sağlayıcıyı geçersiz kılar.
- Projeler ekranı: "Yeni proje"nin altında ortalı `TextButton` "Arşiv" (48 dp en küçük dokunma alanı, `accentStrong`).
- Metinler: `archiveLink`, `archiveTitle`, `archiveEmpty`, `archiveArchivedOn`, `archiveLastStage`; `flutter gen-l10n` ile üretilen dosyalar.
- Widget testleri (`test/presentation/team/archived_projects_screen_test.dart`, 8 test): bağlantının yeri ve ekranı açması, proje listesi boşken bağlantı, liste ve alanlar ile köprü sırası, `archivedAt` boş, satıra dokunma, boş durum, hata ve yeniden deneme, 390 dp ve metin ölçeği 2.0.
- D2 goldenleri (`D2.png`, `D2-bos.png`) güncellendi. Fark görüntüsüyle denetlendi: değişen tek şey "Arşiv" bağlantısı (%0,04, 484 px).

## Plandan sapmalar

- Bağlantı, proje listesi boşken de görünür (boş durumdaki "Yeni proje" düğmesinin altında). Neden: bütün projeler kaldırılmışsa liste boştur ve arşive tek yol bu bağlantıdır. Liste yüklenmeden ya da hata varken görünmez.

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
