# MA-2: doğrulamada takılan işi telefondan kurtarma, telefon tarafı

Sınıf: `risk:dusuk`. Yetki: `YETKILER.md` Y-017. Karar: K-044 sıra 1. Uygulayan: Claude Code (Sonnet 5.5), tek oturum, kendi worktree'si. Dal: `is/<no>-ma-2-kurtarma-telefon`. Rapor: `docs/superpowers/reports/2026-11-30-ma-2-dogrulama-kurtarma-telefon-rapor.md`. MA-1 (köprü) ile aynı anda yürür; köprüye değil, MA-1 planındaki sözleşmeye göre yazılır.

## Beş satır

- **Sonuç:** Projenin takıldı ekranında doğrulama düşmüşse ana düğme "Geliştiriciye geri gönder" olur. Düğme isteğe bağlı not alanı olan sayfayı açar (mevcut `NoteSheet`). Retry reddedilirse neden takıldı kartının içinde kalıcı görünür, yalnız snackbar'da kaybolmaz.
- **Neden:** K-044, ana akışın uçtan uca eksikleri. Bugün doğrulaması iki kez düşen proje telefondan kurtarılamıyor; reddedilen retry'ın nedeni de kısa bir snackbar'da kayboluyor.
- **En küçük kanıt:** Ağ geçidi, notifier ve widget testleri yeşil. Eski köprü gövdeyi yok sayar, düğme yine çalışır (bugünkü retry).
- **Maliyet:** tek oturum, tahmin 45–60 dk. Kurucu yükü: yok.
- **Dur:** Sözleşmede eksik ya da çelişkili bir alan çıkarsa tahmin etme; dur ve rapora yaz.

## Sözleşme

`docs/superpowers/plans/2026-11-30-ma-1-dogrulama-kurtarma-kopru.md` "Sözleşme" bölümü, birebir. Telefon yalnız gönderir ve gösterir; düzeltmeye mi gideceğine köprü karar verir.

## Kapsam

Değişir: `team_gateway.dart` ve `http_team_gateway.dart` (`retry(jobId, {String? note})`, not varsa JSON gövde), `presentation/team/project_detail_notifier.dart` ve `project_detail_screen.dart` (düğme etiketi ve not sayfası; son retry reddinin metni durumda tutulur), `widgets/failure_card.dart` (isteğe bağlı ret satırı), `app_tr.arb` ve üretilen yerelleştirme, `mobile/test/**` (sahte ağ geçitleri yeni imzayı alır), rapor.

Dokunulmaz: `bridge/**`, `src/**`, `pubspec.yaml` ve kilit, telefon veritabanı şeması, öteki ekranlar.

## Görevler

- [ ] **Görev 1, ağ geçidi:** `retry`'a isteğe bağlı not. Not yoksa gövdesiz istek (bugünkü gibi). Testler: gövdeli ve gövdesiz istek, 409 metninin `Rejected` olarak gelmesi.
- [ ] **Görev 2, durum ve ekran:** Takılan iş `verify` ve `quality.fixable == true` ise ana düğme "Geliştiriciye geri gönder" olur ve `NoteSheet`'i açar. Başlık, açıklama ve ipucu `app_tr.arb`'de; not boş bırakılabilir. Öteki durumlarda "Yeniden dene" aynen kalır. Retry 409 dönerse metin `FailureCard`'ın altında ayrı bir satır olarak durur ve sonraki başarılı yenilemede silinir. Testler: iki düğme durumu, notlu ve notsuz gönderim, 409'da kartta metin, 390 px'te taşma yok.
- [ ] **Görev 3, teslim:** `dart format --set-exit-if-changed lib test`, `flutter analyze` (sıfır bulgu), `flutter test`, `flutter build apk --debug`. Test sayısı önce ve sonra. Taslak PR, issue'ya tek satır, dur.

## Global Constraints

Kök `AGENTS.md` ve `docs/flutter/KURALLAR.md`. Cihaz ve köprü çalıştırılmaz. Yeni paket yok. Renk, aralık ve yazı tipi `presentation/theme/` sabitlerinden. En çok bir düzeltme turu. Başlangıç ve bitiş saati rapora.

## Kabul

Mimar farkı okur, denetimleri kendi kopyasında koşar, sözleşmeye uyumu testlerden doğrular. `risk:dusuk`: denetçi ACCEPT'i aranmaz. Birleştirme Y-019.
