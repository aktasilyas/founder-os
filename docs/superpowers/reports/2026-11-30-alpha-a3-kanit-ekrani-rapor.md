# ALPHA-A3 kanıt ekranı ve kısa liste: rapor

- **Plan:** `docs/superpowers/plans/2026-11-30-alpha-a3-kanit-ekrani.md` (blob `e16cc9f`)
- **Issue:** #155. **Dal:** `is/155-alpha-a3`. **Taban:** `28df1af`.
- **Uygulayan:** Claude Code (Opus 5.5), tek oturum, kendi worktree'si. Alt ajan yok.

## Durum

Bitti — İlyas'ın kabulünü bekliyor. Düzeltme turu R1 (#155 yorum 7289859944) uygulandı; `4fc0916` için yazılan ACCEPT'ler geçersiz, yeni uçta mimar incelemesi ve denetçi ile Codex CTO karşı kontrolü bekleniyor.

## Kaldığı yer

- Son biten görev: R1-2 (`fa06dc9`); R1-1 `d7dec25` ve `5d03a68`.
- Sıradaki: yok; PR #167 incelemede.
- Yarım iş: yok.

## Test sayısı

- Önce (taban `28df1af`, ayrı worktree'de ölçüldü): 1695.
- Görev 1 sonrası: 1705, hepsi yeşil.
- Görev 2 sonrası: 1716, hepsi yeşil.
- R1 sonrası: 1720, hepsi yeşil (önce 1716; +4).

## Düzeltme turu R1

Taban `4fc0916`. Kaynak: Codex CTO CHALLENGE (PR #167 yorum 7289837697), mimarın turu (#155 yorum 7289859944).

- **R1-1** (`evidence_sheet.dart`; `d7dec25`, `5d03a68`): `addManual` sonrasındaki gezinme (başarı ve `NotFoundIssue`) ve `setState` yalnız `mounted` ve `ModalRoute.of(context)?.isCurrent` iken yapılır; kapanış animasyonundaki sayfa artık alttaki fikir ayrıntısını kapatmaz. İptal `_busy` iken pasif. İkinci commit yalnız `use_build_context_synchronously` için `mounted` denetimini açık yazar.
  - Testler önce yazıldı ve kırmızı görüldü (`IdeaDetailScreen` bulunamadı): `evidence_section_test.dart` "kayıt beklerken sayfa kapanırsa" grubu: başarı, `NotFoundError` (ikisinde de ayrıntı ekranda kalır, istisna yok), İptal'in beklerken pasifliği. Sahte depo `test/support/fake_evidence.dart` isteğe bağlı `add` alır (`Completer` ile bekletilir). Sayfa testte `Navigator.pop` ile kapatılır (geri tuşu ve sürüklemeyle aynı yol).
- **R1-2** (`ideas_screen.dart`; `fa06dc9`): `summariesError != null` iken havuz boş olsa da `LoadFailure` (`evidence-summaries`) ve Yenile görünür; boş havuz metni altında kalır.
  - Test önce kırmızı görüldü: `import_and_shortlist_test.dart` "boş havuzda da özet hatası görünür; Yenile yeniden okur" (araştırmadaki tek fikir, boş havuz; hata satırı metnin üstünde; Yenile ile `summaryCalls` 2 olur ve hata kalkar).
- Denetimler (`mobile`): `dart format --set-exit-if-changed lib test` 0 değişiklik; `flutter analyze` sıfır bulgu; `flutter test` 1720/1720; `flutter build apk --debug` başarılı. Golden değişmedi.

## Görev 2: aktarım ve kısa liste

- Aktarım düğmesi ve bildirim Görev 1'deki bölümde yazıldı (`evidenceImportableProvider` → A2 `watchImportable`; bildirim "n kanıt eklendi, m atlandı", issue'daki bağlayıcı nota göre). Görev 2 testleri bunu sınar.
- `ideas_screen.dart`: havuz `rankPool` ile sıralanır (`rankIdeas` + ilk üçten puanı pozitif olanlar). Özetler yüklenirken ya da hatada depo sırası kalır, etiket verilmez; hatada havuz bölümünde `LoadFailure` (`evidence-summaries`). `_partition` değişmedi.
- `widgets/idea_card.dart`: isteğe bağlı `shortlistScore`; varsa "Kısa liste" etiketi ve "Puan n". Etiketler `Wrap` içinde, bekleme çipiyle 390 px'te taşmaz.
- Testler (`test/presentation/evidence/import_and_shortlist_test.dart`, 11): kabul edilmiş dosyada düğme ve aktarım, ikinci aktarımda "0 kanıt eklendi, 3 atlandı"; bekleyen dosyada ve dosyasızda düğme yok; eski kabul + yeni bekleyen dosyada aktarım kabul edilmiş dosyadan; puana göre sıra; tam eşitlikte depodaki `z, a` ekranda `a, z` (kimlikler fikstürle sabit, depo sırası testte doğrulanır); negatif kanıtsızın altında; dört pozitiften üçü etiketli; pozitif yoksa etiket yok; ayrıntıda ekleyip dönünce sıra ve etiket kendiliğinden değişir; özetler yüklenirken etiket yok; hata satırı.

## Görev 1: bölüm ve giriş

- `presentation/evidence/evidence_section.dart`: özet satırı (destekler, çelişir, puan), "Dosyadan aktar" (yalnız `watchImportable` `true` iken), en yeni üstte liste. Satırda metinli yön etiketi (`StatusTag`; Destekler / Çelişir), güç ve tarih, iddia, kaynak (adreste yalnız alan adı). Yüklenirken gösterge, hatada `LoadFailure` (`evidence-load`), boş metin yalnız gerçekten boşken.
- `presentation/evidence/evidence_sheet.dart`: yakalama sayfasıyla aynı biçim. Yön, güç, iddia (280), kaynak (500), tarih (varsayılan `clockProvider` ile bugün; UTC gece yarısı olarak yazılır, dosyadan gelen kanıtlarla aynı). `ValidationError` alanın altında, `DuplicateEvidenceError` var olan kaydın türü ve gücüyle sayfada; sayfa kapanmaz.
- `idea_detail_screen.dart`: bölüm `_statusBlock` (ve karar yükleme hatası) sonrasında, `_ImportanceCard`'dan önce; her durumda görünür.
- Metinler `app_tr.arb` içinde `evidence*` önekiyle.
- Testler (`test/presentation/evidence/evidence_section_test.dart`, 10): boş durum; araştırmada ve karara bağlanmışta görünür; liste, özet, sıra, alan adı; elle destekleyen; elle çelişen; tekrar; geçersiz alan (iddia ve kaynakta denetim karakteri); 390 px taşma yok; yükleniyor; hata ve Yenile.

## Görev 3: teslim

- `flutter test --update-goldens test/goldens`: 47 golden testi yeşil. Görev 2 yeni görüntü değiştirmedi; toplam değişen 7 görüntü yukarıda sayılı (hepsi Görev 1).
- `dart format --set-exit-if-changed lib test`: 0 değişiklik.
- `flutter analyze`: sıfır bulgu.
- `flutter test`: 1716/1716 yeşil (önce 1695; +21 yeni test).
- `flutter build apk --debug`: başarılı.
- Cihaz ve köprü çalıştırılmadı.

## Plandan sapmalar

- **Üçüncü sağlayıcı.** Sözleşme 5 iki sağlayıcı sayar. Sözleşme 3'ün istediği `watchImportable` akışını ekranda tutmak için `evidenceImportableProvider(id)` de eklendi; yeni bir seçim değil, A2 akışının aynısıdır.
- **Var olan testlere dokunuldu (kapsam `mobile/test/**`).** `AppHarness` kanıt deposunu bağlar ve isteğe bağlı `newId` alır. Kendi `ProviderScope`'unu kuran beş test dosyasına `FakeEvidenceRepository` (yeni, `test/support/fake_evidence.dart`) eklendi. `idea_detail_screen_test.dart` içinde iki test bölümün uzattığı sayfaya uyarlandı (geçmişe kaydırma; hata testinde uzun ekran). Beklentiler değişmedi.

## Golden görüntüler

Görev 1'de değişenler (ayrıntı sayfalarına kanıt bölümü girdi): `A3.png`, `A3-karar.png`, `A4.png`, `A5.png`, `A5-reddedildi.png`, `A6.png`, `C2-K1.png`.

## Sorunlar

- Çözülen: `pageBack` go_router sayfasında geri düğmesi bulamadı; testte `GoRouter.pop` kullanıldı.

## Ertelenen bulgular

- `presentation/ideas/capture_sheet.dart` aynı kalıbı taşıyor: İptal kayıt beklerken etkin ve `await` sonrası `pop` yalnız `mounted` ile korunuyor; geç biten kayıt alttaki rotayı kapatabilir. A3'ten önce vardı; R1 kapsamı dışında, düzeltilmedi (mimarın notu: ayrı iş).

## İlyas'tan beklenen

Yok (cihaz ve köprü çalıştırılmaz).

## Mimara sorular

Yok.
