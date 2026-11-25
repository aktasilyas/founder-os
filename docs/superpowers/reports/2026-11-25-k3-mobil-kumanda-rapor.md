# K3 mobil kumanda — rapor

## Durum
Sürüyor.

## Kaldığı yer
- Son biten görev: Görev 2 (`team` alanı, saf Dart).
- Sıradaki görev: Görev 3 (HTTP geçidi). Görev 1 (köprü ekleri) Görev 6'dan sonraya alındı (bkz. Plandan sapmalar).
- Yarım kalan iş: yok.

## Görev notları

### Görev 2
- Kırmızı: `flutter test test/domain/team` → 5 test dosyası derlenemedi (`Method not found: 'sortForList'` vb.). Yeşil: 82 test. Tam kapı: biçim, analiz (0), 397 test, `tool/audit.sh` temiz, `flutter build apk --debug`.
- `bilinmeyen evre` (`unknown`) listede en sonda, durdurulan/birleştirilenden sonra ayrı grup.
- `teamBoard`: durum rolün aşamasındaki son işten; `queued` → boşta, `waitingGate`/`approved`/`rejected`/`done` → tamam, `failed`/`cancelled` → takıldı. `lastActivity` yalnız o işin (`jobId`) olaylarından alınır (yeniden denemede eski iş sızmaz).
- `gateJob`: son iş `waitingGate` ve projede `gate` doluysa; K1'den göçen `gate: null` proje karar kartı çıkarmaz (K2 raporu, Görev 6 notu).
- `recommendationLine` satırı "Öneri: go" biçiminde döner (`**`, madde işareti, baştaki boşluk atılır).
- `lastEventAt` isteğe bağlı (köprü Görev 1 henüz yok). Olay `type`/`agent`/`globalId` zorunlu; bilinmeyen `type`/`stage` `unknown`.

## Ekranlar: K3-EKRANLAR'dan farklar
| Ekran | Fark | Neden |
|---|---|---|

## Paketler
| Paket | Sürüm | Neden | Lisans | Ağ |
|---|---|---|---|---|

## Plandan sapmalar
- Görev sırası: Görev 1 (köprü) Görev 2-6'dan sonra yapılır. Neden: K2b'nin gerçek koşusu sürerken köprü `bin/Debug` altından çalışıyor (derleme kilitlenir) ve K2b oturumu köprü dosyalarına (ör. `bridge/README.md`) hâlâ yazıyor. Mobil görevler köprü sözleşmesini planın Görev 1 tablosundan alır.

## Sorunlar
Yok.

## Ertelenen bulgular
Yok.

## İlyas'tan beklenen
Şimdilik yok.

## Mimara sorular
Yok.
