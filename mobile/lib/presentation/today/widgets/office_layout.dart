import 'package:flutter/widgets.dart';
import 'package:founder_os/domain/team/office_state.dart';

/// Ofisteki bir masa yeri: karakter görselinin yatay ortası ([x]) ve
/// ayakların bastığı çizgi ([y]), ikisi de kart genişliği W'nin kesri.
class OfficeSlot {
  const OfficeSlot({required this.role, required this.x, required this.y});

  final String role;
  final double x;
  final double y;
}

/// D1 ofis sahnesinin yerleşimi (D-EKRANLAR "D1 Bugün (ofis)"). Bütün ölçüler
/// kart genişliği W'nin kesridir; yeni rol [slots] listesine yeni satırdır.
abstract final class OfficeLayout {
  /// Sahne W × 0,817 W (350 × 286).
  static const double sceneAspect = 286 / 350;

  /// `oda.png` (1170 × 1400): genişlik, sol ve üst.
  static const double roomWidth = 0.9026,
      roomLeft = 0.0486,
      roomTop = -0.12,
      characterWidth = 0.288,
      footLine = 0.86;

  static const double roomAspect = 1400 / 1170;

  /// Karakter görseli 512 × 640.
  static const double characterAspect = 640 / 512;

  /// Karakter görselinde başın yatay yeri ve tepesi (görselin kesri); balon
  /// bunun üstüne oturur.
  static const double headX = 0.37, headTop = 0.29;

  /// Balon: en çok 0,45 W; iç boşluk 5/10; sahne kenarından en az 6.
  static const double bubbleMaxWidth = 0.45;
  static const double bubblePaddingV = 5, bubblePaddingH = 10;
  static const double bubbleInset = 6;

  /// Çizim sırası y'ye göre (arkadaki önce).
  static const List<OfficeSlot> slots = [
    OfficeSlot(role: 'arastirmaci', x: 0.394, y: 0.480),
    OfficeSlot(role: 'sef', x: 0.663, y: 0.571),
    OfficeSlot(role: 'gelistirici', x: 0.337, y: 0.663),
    OfficeSlot(role: 'inceleyici', x: 0.611, y: 0.760),
  ];

  static const room = 'assets/office/oda.png';

  /// Rolün pozdaki görseli: `assets/office/<rol>_<poz>.png`.
  static String poseAsset(String role, Pose pose) {
    final name = switch (pose) {
      Pose.working => 'calisiyor',
      Pose.done => 'bitti',
      Pose.stuck => 'takildi',
      Pose.waiting => 'bekliyor',
    };
    return 'assets/office/${role}_$name.png';
  }

  /// [w] genişliğindeki kartta yerin karakter dikdörtgeni.
  static Rect characterRect(OfficeSlot slot, double w) {
    final width = characterWidth * w;
    final height = width * characterAspect;
    return Rect.fromLTWH(
      slot.x * w - width / 2,
      slot.y * w - footLine * height,
      width,
      height,
    );
  }

  /// Karakterin başının tepesi (balonun dayandığı nokta).
  static Offset headAnchor(Rect character) => Offset(
    character.left + headX * character.width,
    character.top + headTop * character.height,
  );
}
