# RADAR-2b: fikir ile proje bağı (telefon)

Sınıf: `risk:dusuk` (telefon; veritabanı şeması değişmez, yeni paket yok). Yetki: `YETKILER.md` Y-017. Uygulayan: Claude Code (Sonnet 5.5), tek oturum, kendi worktree'si. Dal: `is/<no>-radar-2b`. Rapor: `docs/superpowers/reports/2026-11-30-radar-2b-fikir-proje-bagi-telefon-rapor.md`. Köprü sözleşmesi: RADAR-2a planı (`docs/superpowers/plans/2026-11-30-radar-2a-fikir-proje-bagi.md`, #137). Bu iş RADAR-2a'yı beklemez: yalnız o sözleşmeyi kullanır, testler sahte ağ geçidiyle koşar.

## Beş satır

- **Sonuç:** "Projeye dönüştür" isteğe fikrin kimliğini (`sourceIdeaId`) ekler. Fikirden açılmış arşivlenmemiş bir proje köprünün listesinde görünüyorsa fikir ekranındaki düğme "Projeye git" olur ve o projeyi açar. Köprü 409 `ideaHasProject` dönerse sayfa kapanır ve var olan proje açılır.
- **Neden:** RADAR-1'de bağ kalıcı değildi; aynı fikirden ikinci proje açılabiliyordu. Köprü tarafı RADAR-2a'da; bu dilim kurucunun gördüğü yüzü bağlar.
- **En küçük kanıt:** birim ve widget testleri yeşil; alanı taşımayan (eski) köprü yanıtıyla da uygulama bugünkü gibi çalışır.
- **Maliyet:** tek oturum, tahmin 45–60 dk. Kurucu yükü: yok.
- **Sınır:** Eski köprü `sourceIdeaId`'yi bilmez, saklamaz ve ikinci projeyi engellemez. Telefon bunu kapatmaya çalışmaz ve kapattığını iddia etmez (denetçi, PR #138). Bağ yalnız opak bir kimliktir; "go" kararının ya da yetkinin kanıtı değildir.

## Sözleşme

1. **Çözümleme:** `TeamProjectSummary` (ve `TeamProject`) isteğe bağlı `String? sourceIdeaId` taşır. `team_decoding.dart` `sourceIdeaId` alanını okur; yoksa, `null`sa ya da dize değilse `null`. Öteki alanların çözümlemesi değişmez.
2. **İstek:** `TeamGateway.createProject`'e isteğe bağlı `String? sourceIdeaId`; HTTP gövdesine yalnız doluysa `'sourceIdeaId': ?sourceIdeaId` girer. Öteki çağrılar değişmez.
3. **Hata:** `Rejected`'e isteğe bağlı `String? projectId`; `_failure` gövdede `projectId` dizesi varsa doldurur. Var olan alanlar değişmez.
4. **Sayfa:** `showNewProjectSheet` ve `NewProjectSheet` isteğe bağlı `sourceIdeaId` alır ve `createProject`'e geçirir. Yanıt `Rejected(rule: 'ideaHasProject', projectId: p)` ise (p dolu): `projectsProvider` ve `activeProjectLimitProvider` yenilenir, sayfa kapanır, `/proje/<p>` açılır; kimlik çakışması döngüsü (`-2`, `-3`) bu kuralda çalışmaz. `projectId` yoksa iletinin metni bugünkü gibi hata olarak görünür.
5. **Fikir ekranı:** `IdeaStatus.go` ve geçerli karar "go" iken: `projectsProvider` verisi varsa ve içinde `sourceIdeaId == idea.id` ve `archivedAt == null` olan proje varsa (birden çoksa en yenisi) birincil düğme `l.goToProject` ("Projeye git") olur ve `/proje/<id>` açar. Öteki her durumda (yükleniyor, hata, köprü kurulmamış, eşleşme yok) bugünkü "Projeye dönüştür" kalır ve `sourceIdeaId: idea.id` ile sayfayı açar. Ekran köprü hatası göstermez.
6. Telefon veritabanı şeması, `pubspec.yaml` ve kilit, `bridge/**` değişmez.

## Kapsam

Değişir: `mobile/lib/domain/team/team_project.dart`, `team_errors.dart`, `team_gateway.dart`, `team_decoding.dart`; `mobile/lib/data/team/http_team_gateway.dart`; `mobile/lib/presentation/team/new_project_sheet.dart`; `mobile/lib/presentation/ideas/idea_detail_screen.dart`; `app_tr.arb` ve üretilen yerelleştirme; derleme için zorunlu sahte ağ geçidi imzaları (`mobile/test/**`); yeni testler; rapor.

Dokunulmaz: `bridge/**`, `src/**`, öteki ekranlar, tema sabitleri, veritabanı ve göçler.

## Görevler

- [ ] **Görev 1, veri (sözleşme 1–3):** testler önce. Çözümleme: alan var, yok, `null`, sayı. İstek gövdesi: alan doluyken var, boşken yok. `_failure`: `projectId` var ve yok.
- [ ] **Görev 2, sayfa (sözleşme 4):** widget testleri: `sourceIdeaId` sahte ağ geçidine ulaşır; `ideaHasProject` + `projectId` → sayfa kapanır ve `/proje/<p>` açılır, ikinci istek gönderilmez; `projectId` yoksa hata metni görünür; mevcut `projectIdTaken` ve `activeProjects` testleri değişmeden geçer.
- [ ] **Görev 3, fikir ekranı (sözleşme 5):** widget testleri: eşleşen aktif proje → "Projeye git" ve doğru yol; eşleşen yalnız arşivli proje → "Projeye dönüştür"; liste hatası → "Projeye dönüştür"; "go" dışı durumlarda iki düğme de yok; 390 px'te taşma yok.
- [ ] **Görev 4, teslim:** `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`, `flutter build apk --debug`. Test sayısı önce ve sonra. Taslak PR, issue'ya tek satır, dur.

## Global Constraints

Kök `AGENTS.md` ve `docs/flutter/KURALLAR.md`. Cihaz ve köprü çalıştırılmaz. Yeni paket yok. Renk, aralık ve yazı tipi `presentation/theme/` sabitlerinden. Bütün metin `app_tr.arb`'de. En çok bir düzeltme turu. Sözleşmeyle kod çelişirse rapora "takıldı" yaz ve dur.

## Kabul

Mimar farkı okur, denetimleri kendi kopyasında koşar. `risk:dusuk`: denetçi ACCEPT'i aranmaz. Birleştirme Y-019. Uçtan uca deneme (telefon + RADAR-2a köprüsü, sentetik fikir) iki dilim de birleşince, kurucu başındayken ve K-024 şart 2 ile.
