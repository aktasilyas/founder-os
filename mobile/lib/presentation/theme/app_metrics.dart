import 'package:flutter/widgets.dart';

/// Aralıklar (`TASARIM.md` "Köşe, boşluk, gölge").
abstract final class AppSpacing {
  static const double xs = 4;
  static const double s = 8;
  static const double titleGap = 10;
  static const double inner = 12;
  static const double m = 16;
  static const double screen = 20;
  static const double section = 20;
  static const double l = 24;

  /// D ekranlarında bölümler arası ve alan iç boşluğu.
  static const double group = 14;
  static const double fieldPadding = 14;

  static const double cardPadding = 18;
  static const double listCardPadding = 16;

  static const double buttonHeight = 48;
  static const double buttonPaddingH = 18;
  static const double minTouch = 48;

  static const double navHeight = 68;
  static const double navInset = 16;
  static const double navBottom = 18;
  static const double captureButton = 50;

  /// Sayaç ve adım kutuları arası (A1, C1).
  static const double tileGap = 10;

  /// İlk açılış (C1): simge kutusu, üst boşluk, yatay kenar.
  static const double emptyIcon = 88;
  static const double emptyTop = 70;
  static const double emptyInset = 28;
}

/// Köşe yarıçapları.
abstract final class AppRadius {
  static const double field = 14;
  static const double button = 16;
  static const double listCard = 18;
  static const double infoBox = 20;
  static const double card = 24;
  static const double nav = 26;
  static const double bar = 28;
  static const double sheet = 28;
  static const double sheetTop = 32;
  static const double pill = 999;
}

/// Gölgeler. Renk `#1F2440`; %5 -> 0x0D, %9 -> 0x17, %10 -> 0x1A.
abstract final class AppShadows {
  static const _ink = 0x1F2440;

  static const card = [
    BoxShadow(
      color: Color(0x0D000000 | _ink),
      offset: Offset(0, 4),
      blurRadius: 14,
    ),
  ];

  static const focusCard = [
    BoxShadow(
      color: Color(0x17000000 | _ink),
      offset: Offset(0, 10),
      blurRadius: 28,
    ),
  ];

  static const sheet = [
    BoxShadow(
      color: Color(0x1A000000 | _ink),
      offset: Offset(0, -8),
      blurRadius: 28,
    ),
  ];
}

/// Simge boyutları.
abstract final class AppIconSize {
  /// Etiket içindeki simge ("Ajan önerisi").
  static const double tag = 12;
  static const double s = 14;
  static const double m = 18;
  static const double l = 20;
}

/// Küçük göstergeler (geçmiş satırı noktası).
abstract final class AppDot {
  static const double bullet = 5;

  /// D1 durum satırının noktası.
  static const double status = 10;

  /// D9 bağlantı kartının noktası.
  static const double link = 12;
}

/// A5 adımlar kartı: numara dairesi ve adım düğmesinin en küçük genişliği
/// (Figma "Ajana ver" ve "İçe aktar" 160 birim).
abstract final class AppStep {
  static const double number = 28;
  static const double actionMinWidth = 160;
}

/// Araştırma dosyası (A7, A8): sayaç rozetinin en küçük genişliği ve madde
/// işaretinin üst boşluğu (13/19 satırda 5 birimlik noktayı ortalar).
abstract final class AppBrief {
  static const double badge = 24;
  static const double bulletTop = 7;

  /// A7 rakip satırında kaynak çipinin en büyük genişliği (uzun alan adı
  /// kısaltılır).
  static const double chipMaxWidth = 160;
}

/// D3-D6 proje detayı: akış kartının en çok satırı, takıldı kartında
/// hatanın gösterilen en çok satırı.
abstract final class AppTeam {
  static const int highlights = 6;
  static const int failureLines = 3;
}

/// D ekranları: aşama çubuğu (altı parça) ve avatar ölçüleri.
abstract final class AppStageBar {
  static const int segments = 6;
  static const double height = 6;
  static const double gap = 4;

  /// Geçerli parçanın durum renginin saydamlığı (%55).
  static const double currentAlpha = 0.55;
}

abstract final class AppAvatar {
  /// "Sırada" avatarı %50 saydamdır.
  static const double dimmedOpacity = 0.5;

  /// Baş harfin yazı boyutunun daireye oranı.
  static const double initialRatio = 0.42;

  /// D10 adım satırı.
  static const double step = 22;

  /// D2 kartının son durum satırı.
  static const double card = 24;

  /// Akış ve belge satırı (D3-D6).
  static const double feed = 28;

  /// Karar satırı, takıldı kartı ve D7 üst bilgisi.
  static const double decision = 32;

  /// D3 takım şeridi.
  static const double team = 40;

  /// D3 "Şu an" kartı.
  static const double now = 44;

  /// D8'in üst üste binen avatar satırı: boyut, `bgCard` kenar, binme payı.
  static const double stack = 26;
  static const double stackBorder = 2;
  static const double stackOverlap = 6;
}
