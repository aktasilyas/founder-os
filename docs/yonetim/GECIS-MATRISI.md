# Geçiş matrisi: eski kayıt → yeni madde

Kesimden (GP-08, #286) önceki her korunan karar, yürürlükteki her yasak ve geçiş yetkisinin kalan maddeleri için yeni yerini gösterir. Bu dosya tarihsel kayıttır: yetki vermez, eski numaralar yalnız kaynak göstermek için durur. Eski giriş dosyaları bu matris hazır olmadan silinmez.

**Makine denetimi.** `ci`, tablolardaki "Yeni yer" sütununu okur (`.github/ci/talimat.py`). Her satır en az bir hedef taşır ve her hedef var olmalıdır; yoksa `ci` kırmızıdır. Hedef yazımı:

- `ISLETIM §N` ya da `ISLETIM §N.M`: `ISLETIM.md`'de `## N.` başlığı ve (varsa) o bölümdeki `M.` numaralı madde.
- `KR-nnn`: `KARARLAR.md`'de o numaralı satır.
- `P0 <ad>`: `P0.md`'de `## <ad>` başlığı.
- `skill <ad>`: iki skill klasöründe `<ad>/SKILL.md`.

## 1. Korunan kararlar (Tablo I-1: KEEP)

| Eski kaynak | Hüküm | Yeni yer |
|---|---|---|
| K-005 | Yeni geniş planlama döngüsü yok | KR-002; ISLETIM §5.13; ISLETIM §8 |
| K-007 | Geceye özgü yetki kalıcılaşmaz | KR-003 |
| K-016 | Başarı ölçüleri | KR-004 |
| K-028 | Önce hazır çözüm | KR-005; skill fos-lider |
| K-008 | Yeni donanım, ücretli API yedeği ve işveren verisi yok | KR-006; ISLETIM §5.5; ISLETIM §5.8 |
| K-012, K-017 | Kurucu mesaj taşımaz; teknik mesaj GitHub'da | KR-007; ISLETIM §3.8 |
| K-014 | Ayrı orkestrasyon projesi yok | KR-008; ISLETIM §5.9 |
| K-022 | İşe tek yazan; sağlayıcılar arası otomatik geçiş yok | KR-009; ISLETIM §1; ISLETIM §5.12 |
| K-024(2) | Köprü yalnız kurucu başında, sentetik | KR-010; ISLETIM §5.4 |
| K-030(3) | Ticari koşul özeti | KR-011; ISLETIM §5.7 |
| K-046 | Codex yorumla tetiklenmez | KR-012; ISLETIM §5.12 |
| K-047 | Sentetik sonuç ticari GO olamaz | KR-013; ISLETIM §5.7 |
| K-048 | AUTONOMY-READY'ye kadar satış amaçlı ürün yok | KR-014; ISLETIM §5.7 |
| Y-018 | Komut koşturma hakkı ve "yok" listesi (daraldı: yerelde derleme ve test, çalışma kopyası kaldırma ve oturum arşivleme hakları taşınmadı) | KR-020; ISLETIM §3.7; ISLETIM §5.11 |
| `idea-research` | Ürünün araştırma skill'i değişmez | KR-029; skill idea-research |

## 2. Uyarlanan kararlar (Tablo I-1: ADAPT ve ADOPT)

| Eski kaynak | Uyarlama | Yeni yer |
|---|---|---|
| K-004 | Gözetimsiz iş yalnız bulutta ve Bulut Kapısı'ndan sonra; otomatik birleştirmeyi yalnız GitHub, `kapi` arkasında yapar | KR-015; ISLETIM §5.1; ISLETIM §5.2 |
| K-006, K-012, K-018 | CTO görevleri Lider'e geçer | KR-016; ISLETIM §1; skill fos-lider |
| K-008 | GitHub Pro istisna değil, ayrı harcama kararı (kabul farkı 7) | KR-006 |
| K-009 | Plan issue'dur | KR-017; ISLETIM §3.1 |
| K-022 | "Otomatik atama, otomatik devralma yok" kalkar; Yürütücü işi seçer, kira devri; tek teknik lider | KR-009 |
| K-013, K-034(4) | Kurucuya kalanlar | KR-018; ISLETIM §10 |
| K-034(5), K-040 | Yerel Kapı'nın yeniden açılma koşulu; Docker Sandboxes yalnız aday | KR-019; ISLETIM §5.3; P0 Yerel Kapı |
| K-014 | Yürütücü tetiği Bulut Kapısı'ndan sonra | KR-008; ISLETIM §6 |
| K-024(1), K-048 | AUTONOMY-READY sırası | KR-014 |
| K-046 | Codex ayağı: köprü R0 ve R1, kurucu başlatır | KR-012; skill fos-yurut |
| Y-005 | Lider; zamanlanmış görev kurma hakkı düşer | KR-023; ISLETIM §1; ISLETIM §5.1 |
| Y-017, Y-027 | Yürütücü | KR-024; ISLETIM §1; skill fos-yurut |
| Y-020 | Tetikli Parti; dört iş sınırı kalır | KR-025; ISLETIM §6 |
| Y-006 | Denetçi yalnız rapor yazar | KR-022; ISLETIM §11 |
| K-053 | Denetçi inceleme etiketi | KR-021; ISLETIM §3; ISLETIM §11; skill fos-lider |
| K-052 | Kapılı Hat, kabul farkları | KR-001; KR-026 |
| `fos-cto` | Lider skill'i | skill fos-lider |
| iki `fos-is` | Yürütücü skill'i | skill fos-yurut |
| #239 | İki sprintlik stok, işe tek PR, mekanik düzeltme, önce yerleşik kural kümesi ve CI | KR-030; ISLETIM §3.1 |

## 3. Süren yasaklar

| Yasak | Eski kaynak | Yeni yer |
|---|---|---|
| Gözetimsiz çalışma (bulut dahil; GP-06 ve kurucu kararına dek) | K-004, Y-033(5) | ISLETIM §5.1; ISLETIM §6; KR-015 |
| N1 açık | Y-033(5); rapor G | ISLETIM §5.3; P0 N1 |
| Yerel F0-2b açık | Y-033(5); rapor G | ISLETIM §5.3; P0 F0-2b |
| A54 açık | Rapor G; kabul farkı sıra 3 | ISLETIM §5.3; P0 A54 |
| Köprü yalnız kurucu başında, sentetik | K-024(2), Y-033(5) | ISLETIM §5.4; KR-010 |
| Harcama, ek abonelik, ücretli API | K-004, K-008, Y-033(5) | ISLETIM §5.5; KR-006 |
| Gerçek sır | Y-033(5) | ISLETIM §5.6 |
| Production yayını | K-004, Y-033(5) | ISLETIM §5.7 |
| Ticari başlatma | K-048, Y-033(5) | ISLETIM §5.7; KR-014 |
| Otomatik birleştirme, otomatik tetik, rutinlerin iş alması | Y-033(5) | ISLETIM §5.1; ISLETIM §5.2 |
| Gözetimsiz üretilen kodun kurucunun Windows hesabında derlenmesi ya da çalıştırılması | Y-033(5); kabul farkı 1 | ISLETIM §5.3 |
| Paralel yürütücü | Y-033(5); kabul farkı 6 | ISLETIM §1 |
| Özel orkestrasyon servisi, yeni veritabanı, yeni donanım | Y-033(5); kabul farkı 7 | ISLETIM §5.5; ISLETIM §5.9 |
| Ayrıcalıklı iş akışı | Kabul farkı 3(e) | ISLETIM §5.9 |
| Kapıyı zayıflatma; güvenlik etiketini ajanın kaldırması | Y-005; rapor E | ISLETIM §5.10 |
| İşveren verisi | K-008 | ISLETIM §5.8 |
| İzin kipini gevşetme, yönetici, kurulum, hesap girişi | Y-018 | ISLETIM §5.11 |

## 4. Geçiş yetkisinin kalan maddeleri (Y-033)

Y-033 bu kesimle biter. Aşağıdakiler yeni yetki eklemeden taşındı.

| Y-033 maddesi | Kalan hüküm | Yeni yer |
|---|---|---|
| (2) Kim yapar | Kalan paketlerin (GP-09a, GP-06, GP-09b, GP-10, GP-07, GP-11 ve Sprint B) sahibi | ISLETIM §6 |
| (2) Tek yürütücü | Aynı anda tek aktif yürütücü | ISLETIM §1 |
| (2) Oturumu kim başlatır | GP-02–GP-04'e özel Lider başlatma izni taşınmadı; oturumu kurucu başlatır | ISLETIM §6 |
| (3) Teslim kanıtı | Bağımsız koşu kanıtı `ci` | ISLETIM §3.2; KR-026 |
| (4) Birleştirme | `.github/**`, yönetim dosyaları ve paket PR'larını yalnız kurucu birleştirir; kapılar her birleşmede | ISLETIM §3.3; ISLETIM §6; ISLETIM §9 |
| (5) Verilmeyenler | Yukarıdaki 3. tablo | ISLETIM §5 |
| (6) Kayıt | Paket issue'suna SHA, test kanıtı, açık risk, sıradaki iş; negatif testi geçmeyen paket kabul edilmez | ISLETIM §6 |

## 5. Kalkanlar (Tablo I-1: REMOVE)

Karşılığı yoktur; tarihtir. K-002 (yerini `ISLETIM.md` aldı). K-021, K-026, K-035, K-041, K-049, K-050, K-051 (ajanlara birleştirme, oturum başlatma ve karşılıklı kabul hakkı veren kararlar). K-030'un "CI yalnız araştırma", K-047'nin iki CTO, K-048'in iki kuyruk maddeleri; K-017'nin "GitHub'a bak" tetiği. Y-008, Y-011, Y-019, Y-023, Y-024, Y-028–Y-032. `MIMAR-DEVIR.md`; onay bağı; iş başına plan PR'ı. Bu tablolarda adı geçmeyen her K ve Y satırı da tarihtir.

## 6. Ertelenenler (Tablo I-1: DEFER)

Yerel gözetimsiz yürütme ve Docker Sandboxes adayının tek, sınırlı yeniden ölçümü (ayrı kurucu kararı); OpenAI'nin barındırılan başlatıcıları; rutinlerin HTTP tetiği; Founder OS'un kendini yönetmesi; ticari hatlar (#111, #116).

## 7. Etiket adları (GP-10'a dek)

Etiketlerin GitHub'daki adları GP-10'da değişir. O güne dek `ISLETIM.md` ve skill'lerdeki durum adları GitHub'da aşağıdaki etiketlerle karşılanır. GP-10 bu tabloyu kaldırır.

| Durum (`ISLETIM.md`) | Bugünkü etiket | GP-10 sonrası |
|---|---|---|
| taslak | `durum:taslak` | `durum:taslak` |
| hazır | `durum:onayli` | `durum:hazir` |
| çalışıyor | `durum:uygulama` | `durum:calisiyor` |
| incelemede | `durum:inceleme` | `durum:incelemede` |
| engelli | `durum:takildi` | `durum:engelli` |
| kurucuda | (karar kartı issue'su) | `durum:kurucuda` |
| R3 işareti | `risk:yuksek`, `risk:guvenlik` | `risk:r3` |
| Denetçi incelemesi bekliyor | `review:chatgpt` | `review:chatgpt` |
| Durdurma | `DUR` (Kontrol issue'su) | `DUR` |

`durum:bitti`, `risk:dusuk` ve `risk:orta` GP-10'da kalkar; kesimden sonra yeni işe konmaz.
