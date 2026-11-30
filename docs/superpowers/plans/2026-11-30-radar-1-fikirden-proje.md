# RADAR-1: kabul edilen fikirden tek dokunuşla proje başlatma (telefon)

Sınıf: `risk:dusuk`. Yetki: `YETKILER.md` Y-017. Karar: K-044 sıra 2 (Opportunity Radar ve doğrulama). Uygulayan: Claude Code (Sonnet 5.5), tek oturum, kendi worktree'si. Dal: `is/<no>-radar-1`. Rapor: `docs/superpowers/reports/2026-11-30-radar-1-fikirden-proje-rapor.md`.

## Beş satır

- **Sonuç:** Kararı "go" olan fikrin detay ekranında ana düğme "Projeye dönüştür" olur. Düğme mevcut "Yeni proje" sayfasını doldurulmuş açar: ad fikrin başlığı, fikir metni başlık ve özet, karar gerekçesi ve (kabul edilmiş araştırma dosyası varsa) araştırma özeti. Kurucu düzenleyip gönderir; köprü projeyi bugünkü gibi açar.
- **Neden:** Radar ve doğrulama telefonda zaten var (M1/M2: havuz, kaynaklı araştırma, karar). Ama "go" kararı bir çıkmaz: `idea_detail_screen.dart`'ta `IdeaStatus.go` için eylem yok, proje sıfırdan elle yazılıyor. Bu dilim fikir kapısını ajan ekibine bağlar (ana akış: fikir → ekip → ürün).
- **En küçük kanıt:** Widget ve birim testleri yeşil. "go" fikirde düğme var, öteki durumlarda yok. Sayfa doğru doldurulmuş açılıyor. Metin `MaxInputLength` (8000) ve ad `MaxNameLength` (80) sınırına kırpılıyor.
- **Maliyet:** tek oturum, tahmin 45–60 dk. Kurucu yükü: yok.
- **Kullanım sınırı:** Köprü kuralı (K-024 şart 2) sürer. Bu bağ bugün yalnız sentetik fikirlerle kullanılır. Kod gerçek ve sentetik fikri ayırmaz; ayırmak bu dilimin işi değil.

## Kapsam

Değişir: `mobile/lib/presentation/ideas/idea_detail_screen.dart` (go eylemi), `mobile/lib/presentation/team/new_project_sheet.dart` (isteğe bağlı başlangıç değerleri: `initialName`, `initialIdea`; varsayılan boş, bugünkü çağrılar değişmez), yeni saf fonksiyon `mobile/lib/domain/ideas/project_seed.dart` (fikir, karar ve isteğe bağlı araştırma özetinden ad ve metin üretir, kırpar), `app_tr.arb` ve üretilen yerelleştirme, `mobile/test/**`, rapor.

Dokunulmaz: `bridge/**`, `src/**`, telefon veritabanı şeması (fikir ile proje arasında kalıcı bağ bu dilimde yok), `pubspec.yaml` ve kilit, öteki ekranlar.

## Görevler

- [ ] **Görev 1, tohum:** `projectSeed(idea, decision, briefSummary?)` → `(name, idea)`. Biçim: başlık, boş satır, özet; "Karar gerekçesi: …"; özet varsa "Araştırma özeti: …". Ad 80, metin 8000 karaktere kırpılır (kelime ortasında kesilirse "…"). Birim testleri: özetli ve özetsiz, uzun metin, boş gerekçe.
- [ ] **Görev 2, ekran:** "go" fikirde birincil düğme (`l.convertToProject`, "Projeye dönüştür"). Kararı ve kabul edilmiş araştırma dosyasının özetini mevcut sağlayıcılardan okur, `showNewProjectSheet(context, initialName:, initialIdea:)` açar. Sayfa başarıyla proje açarsa bugünkü gibi proje ekranına gider. Widget testleri: düğme yalnız "go"da; sayfa doldurulmuş; 390 px'te taşma yok.
- [ ] **Görev 3, teslim:** `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`, `flutter build apk --debug`. Test sayısı önce ve sonra. Taslak PR, issue'ya tek satır, dur.

## Global Constraints

Kök `AGENTS.md` ve `docs/flutter/KURALLAR.md`. Cihaz ve köprü çalıştırılmaz. Yeni paket yok. Renk, aralık ve yazı tipi `presentation/theme/` sabitlerinden. En çok bir düzeltme turu. Başlangıç ve bitiş saati rapora.

## Kabul

Mimar farkı okur, denetimleri kendi kopyasında koşar. `risk:dusuk`: denetçi ACCEPT'i aranmaz. Birleştirme Y-019.
