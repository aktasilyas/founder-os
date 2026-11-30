# BİTİŞ-1: biten projede sonuç kartı (telefon)

Sınıf: `risk:dusuk` (telefon; köprü, şema ve paket değişmez). Yetki: `YETKILER.md` Y-017. Uygulayan: Claude Code (Sonnet 5.5), tek oturum, kendi worktree'si. Dal: `is/<no>-bitis-1`. Rapor: `docs/superpowers/reports/2026-11-30-bitis-1-sonuc-karti-rapor.md`. Aynı anda BAKIM-2 (#144, Codex, yalnız `bridge/**`) yürüyebilir; yazma kapsamları ayrık.

## Beş satır

- **Sonuç:** Proje ekranı, biten projede ne olduğunu söyler. Birleşmiş projede "Ürün hazır" kartı çıkar: bütün işlerin ana dala birleştiğini ve kodun bilgisayardaki hangi proje klasöründe olduğunu yazar; istek eklenebiliyorsa yol haritasına götürür. Durdurulmuş projede "Durduruldu" kartı çıkar: hangi kapıda reddedildiğini ve kurucunun ret notunu gösterir, nasıl devam edileceğini söyler. Başarısız projedeki yanlış etiket düzeltilir.
- **Neden:** Ana akışın son adımı (ürün) telefonda sessiz. `project_detail_screen.dart`'ın `finished` dalı yalnız yol haritası ve belgeler kartını çiziyor; `TeamJob.decisionNote` hiçbir ekranda kullanılmıyor. Başarısız projedeki "Projeyi durdur" düğmesi (`l.projectStop`) aslında arşivliyor (`_archive`); kurucu durdurduğunu sanıp projeyi kaldırıyor.
- **En küçük kanıt:** widget testleri yeşil; 390 px'te taşma yok.
- **Maliyet:** tek oturum, tahmin 45–60 dk. Kurucu yükü: yok.
- **Kapsam dışı:** durdurulmuş projeyi yeniden başlatmak ve arşivdeki projeleri listelemek köprü ister; ayrı iş.

## Sözleşme

1. **Birleşmiş (`TeamPhase.merged`):** `finished` dalında, yol haritası kartının üstünde `ResultCard`: başlık `l.resultMergedTitle` ("Ürün hazır"), metin `l.resultMergedBody(projectId)`: "Bütün işler ana dala birleşti. Kod bilgisayarındaki proje kökünde, `{projectId}` klasöründe." `canRequest(project)` doğruysa ikincil düğme `l.resultAddRequest` ("İstek ekle") yol haritası ekranını açar (bugünkü `_openRoadmap`). Bilgisayar yolu, kullanıcı adı ya da adres gösterilmez; yalnız proje kimliği.
2. **Durdurulmuş (`TeamPhase.stopped`):** aynı yerde `ResultCard`: başlık `l.teamPhaseStopped`. Metin, son `rejected` işin aşamasına göre: kapsam → `l.resultStoppedAtScope`, plan → `l.resultStoppedAtPlan`, birleştirme → `l.resultStoppedAtMerge`, öteki ya da bulunamazsa → `l.resultStoppedGeneric`. O işin `decisionNote`'u doluysa altında "Notun: …" (`l.resultStoppedNote`). Son satır `l.resultStoppedNext`: "Durdurulan proje sürdürülemez. Aynı fikirden yeniden başlamak için projeyi kaldır." Düğme yok; kaldırma bugünkü menüde kalır.
3. **Etiket:** başarısız projedeki ikincil düğmenin etiketi `l.projectStop` yerine `l.projectArchive` ("Projeyi kaldır") olur; davranış (`_archive`) değişmez. `projectStop` başka yerde kullanılmıyorsa arb'den silinir.
4. `ResultCard` yeni dosya `presentation/team/widgets/result_card.dart`. Renk, aralık ve yazı tipi `presentation/theme/` sabitlerinden; var olan kart biçimine uyar. Saf seçim (`stoppedReason(TeamProject)` → kapı türü ve not) `domain/team/` altında, birim testli.
5. Köprü, ağ geçidi, çözümleme, şema, öteki fazlar ve ekranlar değişmez.

## Kapsam

Değişir: `mobile/lib/presentation/team/project_detail_screen.dart`, yeni `mobile/lib/presentation/team/widgets/result_card.dart`, yeni ya da var olan bir `mobile/lib/domain/team/*.dart` (yalnız `stoppedReason`), `app_tr.arb` ve üretilen yerelleştirme, `mobile/test/**` (yeni testler), rapor.

Dokunulmaz: `bridge/**`, `src/**`, `mobile/lib/data/**`, öteki ekranlar, `pubspec.yaml` ve kilit, veritabanı.

## Görevler

- [ ] **Görev 1, seçim (sözleşme 2):** testler önce. `stoppedReason`: kapsamda, planda, birleştirmede reddedilmiş; notlu ve notsuz; reddedilmiş iş yoksa genel.
- [ ] **Görev 2, kart ve ekran (sözleşme 1–4):** widget testleri: birleşmiş projede kart ve proje kimliği; `canRequest` doğruyken "İstek ekle" yol haritasını açar, yanlışken düğme yok; durdurulmuş projede kapıya göre metin ve not; çalışan, kapıda ve başarısız projede kart yok; başarısız projedeki düğme "Projeyi kaldır" ve arşivler; 390 px'te taşma yok.
- [ ] **Görev 3, teslim:** `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`, `flutter build apk --debug`. Test sayısı önce ve sonra. Taslak PR, issue'ya tek satır, dur.

## Global Constraints

Kök `AGENTS.md` ve `docs/flutter/KURALLAR.md`. Cihaz ve köprü çalıştırılmaz. Yeni paket yok. Bütün metin `app_tr.arb`'de. En çok bir düzeltme turu. Sözleşmeyle kod çelişirse rapora "takıldı" yaz ve dur.

## Kabul

Mimar farkı okur, denetimleri kendi kopyasında koşar. `risk:dusuk`: denetçi ACCEPT'i aranmaz. Birleştirme Y-019.
