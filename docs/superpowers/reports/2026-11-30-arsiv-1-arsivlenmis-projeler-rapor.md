# ARŞİV-1 telefonda arşivlenmiş projeler raporu

Issue #158. Plan: `docs/superpowers/plans/2026-11-30-arsiv-1-arsivlenmis-projeler.md` (blob `4690f9e`, taban `6d22745`). Dal: `is/158-arsiv-1`.

## Durum

Sürüyor.

## Kaldığı yer

Görev 1 (ağ geçidi) bitti. Sıradaki: Görev 2 (ekran).

## Görev 1 — ağ geçidi

- `TeamGateway.listArchivedProjects()`; `HttpTeamGateway` `GET /api/projects?archived=true` ister, `decodeProjectList` ile çözer, hata yolu `listProjects` ile aynı (`_call`).
- `FakeTeamGateway`: `archivedProjects`, `archivedFailure`, `archivedCalls`.
- Testler (`test/data/team/http_team_gateway_test.dart`, grup `arşiv listesi (ARSIV-1)`, 6 test): adres ve sorgu, `archivedAt` ve evre, köprü sırası (aynı oluşturma tarihi, farklı arşiv tarihi), boş liste, `archivedAt` boş, hata (401, ayarsız, erişilemez). Önce kırmızı (yöntem yok), sonra 73/73 yeşil.

## Plandan sapmalar

Yok.

## Sorunlar

Yok.

## Ertelenen bulgular

Yok.

## İlyas'tan beklenen

Yok.

## Mimara sorular

Yok.
