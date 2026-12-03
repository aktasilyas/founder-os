# GP-05b: kapi-hukum'un açılması — rapor

Issue #280 (plan: issue gövdesi; yetki Y-033 (1)–(2), kurucu kararı "GP-04 yoluyla, bulut oturumu", 3 Aralık 2026, mimar kaydı ilk yorum). Taban `a91c975b81a68d79e5fad3209a2ea9160b9cc859` (`origin/main`, başlatma anı). Yazan: kurucunun başlattığı Claude Code bulut oturumu. Derleme ve test yalnız GitHub koşucusunda; bu oturumda hiçbir test koşturulmadı (yalnız fixture JSON'unun ayrıştığı denetlendi).

## Durum

Bitti — CTO'nun PR'ı açmasını, PR'ın güncel `main` birleşimindeki `ci` koşusunu (altı iş), denetçinin aynı HEAD ACCEPT'ini ve İlyas'ın kabulünü bekliyor.

## Kaldığı yer

- Son biten: bütün maddeler (A1–A3, B4–B6, C7–C8, D9). Kod commit'i `f4ffdf3`; rapor commit'i bunu izler.
- Sıradaki: CTO PR'ı makine hesabıyla açar; ilk `ci` koşusu teslim kanıtıdır. Kırmızı dönerse düzeltme bu dalda.
- Yarım iş: yok.

## Belirsizlik 12: bulut oturumu iş akışı dosyası itebiliyor mu

**Evet.** `.github/workflows/kapi.yml` değişikliğini taşıyan `f4ffdf3` bu bulut oturumundan `git push` ile ret almadan itildi (yeni dal). Yedek yol (web arayüzünden yükleme) gerekmedi; dalda tek yazan var.

## Plandan sapmalar

1. **Dal adı.** Issue `is/280-gp-05b-kapi-hukum` diyor; bulut oturumunun ortamı itmeyi yalnız `claude/nifty-dirac-gheihx` dalına izinli kılıyor. İş bu dalda. CTO PR'ı bu daldan açar.
2. **PR'ı uygulayıcı açmadı.** Issue Sahiplik tablosu "PR'ı açan: `aktasilyas-ajan`" diyor; `fos-is` becerisindeki "taslak PR aç" adımı bu yüzden uygulanmadı.
3. **`test_kapi.py` `Nobet` testi.** Gerçek `ayar.json` dolunca `nobet.json`'daki `uygulama-kimligi-tanimsiz` senaryosu (ayar üzerine yazmaz, gerçek ayarın `null` kimliğine dayanır) kırmızı dönerdi. `nobet.json` izinli kapsam dışında olduğu için fixture'a dokunulmadı; test, senaryoları `kapi_uygulama_kimligi` ve `kontrol_issue` `null` olan tabanın üzerine kurar (GP-04'teki hâl). İzinli dosya içinde, davranış testi değişmedi.

## Yapılan

**A. `kapi.yml`**
1. `kapi-hukum`'dan `if: ${{ false }}` ve üstündeki yorum kalktı. `needs`, `environment: kapi` ve adımlar aynı.
2. `kapi-kuru`'daki "Anahtarlı adımın durumu" adımı kalktı.
3. Başlık açıklaması: `kapi-hukum` açık; PR'sız koşuda belirteç üretilir, denetim yazılmaz.

**B. `bekci.py` ve testleri**
4. KP8: `kapi-hukum` istisnası (`KAPI_KAPALI_KOSUL`) kalktı; `if: ${{ false }}` dahil her `if:` ihlaldir. Yeni KP8 hükümleri: `kapi-hukum` hem `ref-denetimi`'ne hem `kapi-kuru`'ya bağlıdır (`KAPI_SIRLI_IS_BAGIMLILIKLARI`) ve `environment: kapi` taşır.
5. Mutasyonlar yeni dosyaya göre yeniden yazıldı:
   - "Anahtarlı adımın durumu" adımına dayananlar artık "Hüküm (anahtarsız)" adımına dayanır, aynı kuralla: `pr-yerel-eylem`, `artifact-indirme`, `onbellek` (KP5); `kp9-akis-stili-adim`, `kp9-tek-tirnakli-anahtar`, `kp9-adim-anahtari` (KP9).
   - `if: ${{ false }}` satırına dayananlar `needs: [ref-denetimi, kapi-kuru]` satırına dayanır: `hukum-always`, `hukum-iptal-degilse` (KP8; `if:` ekleme), `kosucu-dizi` (KP10; `runs-on` satırı).
   - `hukum-kosulu-silindi` (koşulun silinmesi artık istenen durum) yerine `hukum-if-false-eklendi`: `if: ${{ false }}` eklenmesi KP8.
   - Yeni: `hukum-if-success`, `hukum-if-pr-varsa` (herhangi bir `if:`; KP8), `hukum-ortam-silindi` (`environment: kapi` silinmesi; KP8 açık hükmü; KP6'daki `eksik-ortam` da sürer), `hukum-kapi-kuru-bagi-yok` (KP8).
   - Korunan sınırlar: `always()`, `!cancelled()`, `hukum-ref-denetimine-bagli-degil`, `kuru-ortam-kapi`, `ref-denetimi-ortam-kapi`, `yanlis-ortam`, `eksik-ortam` değişmeden kırmızı.
6. **Negatif sayısı:** kapi.yml mutasyonları 93 → 97 (aynı sayı eşit girintili koşumda da); `ci_mutasyonlari` 3 → 3.

**C. `ayar.json` ve testi**
7. `makine_kullanicisi: "aktasilyas-ajan"`, `kapi_uygulama_kimligi: 6031604`, `kontrol_issue: 281` (tam sayılar); `tuzak_teli: false`; `aciklama` güncellendi.
8. `test_gercek_ayar`: `assertIsNone` kalktı; üç değerin türü ve değeri, `tuzak_teli is False` doğrulanır.

**D. `kapi.py` (madde 9, PR'sız koşu)**
9. Seçilen yol: ikisi birden. `hukum` PR yokken `--cikti` verilmişse `[]` yazar. `denetim-yaz` dosyayı API kurmadan önce okur: okunamıyor/yok/JSON değil → kapalı-hata (1); nesne listesi değil → kapalı-hata (1); boş liste → "Yazılacak denetim yok", 0. Karar mantığına (`karar`, `denetim_govdesi`, `nobet`) dokunulmadı. Testler `PrsizKosu`: boş liste yazımı, hukum→denetim-yaz zinciri 0, boş liste 0, dosya yok 1, bozuk biçim (8 girdi) 1, okunamayan dosya (klasör) 1; ağ isteği yapılırsa test kırılır.

## Sorunlar

Çözülen: `nobet.json` senaryosunun gerçek ayara bağımlılığı (sapma 3). Açık: yok (CI sonucu henüz yok).

## Ertelenen bulgular

- `kapi_uygulama_kimligi` hem `ayar.json`'da hem ortam değişkeninde (issue açık nokta 5).
- `nobet.json` senaryoları gerçek ayara dayanıyor; gerçek ayar değişince yeniden kırılabilir. Senaryonun ayarı kendisi taşıması önerilir (fixture değişikliği, ayrı iş).

## İlyas'tan beklenen

PR'ın onayı ve birleştirmesi (Y-033 (4)); birleşme sonrası gözlemlerde anahtarla ilgili bir düzeltme gerekirse o düzeltme.

## Mimara sorular

Yok.
