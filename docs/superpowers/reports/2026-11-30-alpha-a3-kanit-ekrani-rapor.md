# ALPHA-A3 kanıt ekranı ve kısa liste: rapor

- **Plan:** `docs/superpowers/plans/2026-11-30-alpha-a3-kanit-ekrani.md` (blob `e16cc9f`)
- **Issue:** #155. **Dal:** `is/155-alpha-a3`. **Taban:** `28df1af`.
- **Uygulayan:** Claude Code (Opus 5.5), tek oturum, kendi worktree'si. Alt ajan yok.

## Durum

Bitti — İlyas'ın kabulünü bekliyor (mimar incelemesi ve denetçi ACCEPT'i, Y-019).

## Kaldığı yer

- Son biten görev: Görev 3 (teslim).
- Sıradaki: yok; taslak PR #167 incelemede.
- Yarım iş: yok.

## Test sayısı

- Önce (taban `28df1af`, ayrı worktree'de ölçüldü): 1695.
- Görev 1 sonrası: 1705, hepsi yeşil.
- Görev 2 sonrası: 1716, hepsi yeşil.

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

Yok.

## İlyas'tan beklenen

Yok (cihaz ve köprü çalıştırılmaz).

## Mimara sorular

Yok.
