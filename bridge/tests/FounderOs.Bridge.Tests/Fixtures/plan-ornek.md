# Mimari

## Teknoloji
- Flutter, Dart 3.

## Yapı
- `lib/main.dart`: giriş.

## Veri
- Cihazda `notes.json`.

## Bağımlılıklar
- `path_provider`: belge klasörü için.
- `cupertino_icons`: `flutter create` ekler.

## Test yaklaşımı
- Birim ve widget testleri.

## Kararlar
- Durum `ChangeNotifier` ile yönetilir: paket gerekmez.

## İtirazlar
Yok

# Yol haritası

## Özellikler
1. Not ekleme ekranı: Alttaki alana not yazıp "Ekle"ye basınca not listenin en üstünde görünür.
2. Not silme ve geri alma: Çöp kutusuna basınca not silinir ve "Geri al" ile geri gelir.
3. Notları cihazda saklama: Uygulamayı kapatıp açınca notlarım yerinde durur.
4. Notları dışa aktarma: "Dışa aktar"a basınca notlarım paylaşma menüsünde açılır.

## Sıra gerekçesi
İskelet önce, sonra veri, en son paylaşım.
