# ARŞİV-1: telefonda arşivlenmiş projeler

| Alan | Değer |
|---|---|
| Sınıf | `risk:dusuk` (telefon; köprüde `?archived=true` zaten var, köprü, şema ve paket değişmez) |
| Yetki | `YETKILER.md` Y-017, Y-028 |
| Uygulayan | Claude Code, tek oturum, kendi worktree'si |
| Dal | `is/<no>-arsiv-1` |
| Rapor | `docs/superpowers/reports/2026-11-30-arsiv-1-arsivlenmis-projeler-rapor.md` |
| Kuyruk | yedek iş (program §4, Y2); Alpha işleriyle aynı yazan yerini kullanır |

## Beş satır

- **Sonuç:** Projeler ekranında bir "Arşiv" bağlantısı olur. Bağlantı kaldırılmış projeleri ad, fikir, kaldırılma tarihi ve son evreyle listeler.
- **Neden:** "Projeyi kaldır" (BİTİŞ-1) projeyi telefondan tümüyle kaybettiriyor. Köprü arşiv listesini veriyor (`ProjectEndpoints.cs` `ListAsync(bool? archived)`), ama telefon bu listeyi hiç istemiyor.
- **En küçük kanıt:** ağ geçidi ve widget testleri yeşil.
- **Maliyet:** tek oturum, tahmin 45 dk. Kurucu yükü yok.
- **Kapsam dışı:** arşivden geri alma (köprüde uç noktası yok) ve arşivlenmiş projenin ayrıntısı.

## Sözleşme

1. **Ağ geçidi.** `http_team_gateway.dart` ve ağ geçidi arayüzü `listArchivedProjects()` alır.
   - İstek: `GET /api/projects?archived=true`.
   - Çözümleme, var olan `TeamProject` çözümlemesiyle yapılır.
   - Hata davranışı `listProjects` ile aynı.
   - Test sahtesi (`test/support/fake_team.dart`) aynı yöntemi alır.
2. **Sağlayıcı.** `team_providers.dart` içine `archivedProjectsProvider` (autoDispose) eklenir.
3. **Ekran.** Yeni `presentation/team/archived_projects_screen.dart`, yol `/projeler/arsiv`.
   - Sıra köprüden geldiği gibidir: `ListArchivedProjectsAsync`, `created_at DESC, rowid DESC`. Yani oluşturma tarihine göre, yeniden eskiye; arşivlenme tarihine göre değil. Telefon yeniden sıralamaz.
   - Liste öğesi var olan `TeamProjectSummary` tipidir.
   - `archivedAt` boşsa tarih satırı gösterilmez ve ekran çökmez.
   - Her satır: ad, fikrin ilk satırı, kaldırılma tarihi (`archivedAt`), son evre etiketi.
   - Satıra dokunulunca bir şey olmaz.
   - Boş durumda tek satır metin; hata durumunda var olan `LoadFailure` ile yeniden deneme.
4. **Bağlantı.** `projects_screen.dart` listesinin altında, "Yeni proje" düğmesinin altında ikincil bir bağlantı: "Arşiv".
5. **Metinler.** `app_tr.arb` içinde, `archive*` önekiyle.

## Kapsam

**Değişir:**
- `mobile/lib/data/team/http_team_gateway.dart`
- ağ geçidi arayüzünün dosyası (`mobile/lib/domain/team/**`; yalnız yeni yöntem)
- `mobile/lib/presentation/team/projects_screen.dart`, `team_providers.dart`
- yeni `archived_projects_screen.dart`
- `mobile/lib/app/router.dart`
- `app_tr.arb` ve üretilen yerelleştirme
- `mobile/test/**`
- rapor

**Dokunulmaz:** `bridge/**`, `src/**`, fikir ve kanıt dosyaları, `pubspec.yaml`.

## Görevler

- [ ] **Görev 1, ağ geçidi (sözleşme 1).** Testler önce:
  - doğru adres ve `archived=true` sorgusu;
  - `archivedAt` ve evre alanlarının çözümlenmesi;
  - sıra: aynı oluşturma tarihli ama farklı arşiv tarihli iki fikstürle, köprünün sırası korunur;
  - boş liste;
  - `archivedAt` boş;
  - hata.
- [ ] **Görev 2, ekran (sözleşme 2–5).** Widget testleri:
  - bağlantı ekranı açar;
  - liste ve alanlar;
  - boş durum;
  - hata ve yeniden deneme;
  - 390 px'te taşma yok.
- [ ] **Görev 3, teslim.**
  - `dart format --set-exit-if-changed lib test`
  - `flutter analyze` (sıfır bulgu)
  - `flutter test`
  - `flutter build apk --debug`
  - Test sayısı, önce ve sonra.
  - Taslak PR, issue'ya tek satır, dur.

## Global Constraints

- Kök `AGENTS.md`, `mobile/AGENTS.md` ve `docs/flutter/KURALLAR.md` geçerlidir.
- Cihaz ve köprü çalıştırılmaz.
- Yeni paket yok.
- En çok bir düzeltme turu.
- Sözleşmeyle kod çelişirse rapora "takıldı" yaz ve dur.

## Kabul

Mimar farkı okur ve denetimleri kendi kopyasında koşar. `risk:dusuk`: denetçinin ACCEPT'i aranmaz. Birleştirme Y-019 ile.
