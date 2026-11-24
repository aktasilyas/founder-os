import 'package:flutter/widgets.dart';

/// Yazı stilleri (`TASARIM.md` "Yazı"). Renk içermez; kullanan yer verir.
/// Bitişik harfler kapalı: Türkçede "fi" i'nin noktasını yutuyor.
abstract final class AppTextStyles {
  static const _family = 'PlusJakartaSans';
  static const _noLigatures = [FontFeature.disable('liga')];

  static TextStyle _s(FontWeight weight, double size, double line) => TextStyle(
    fontFamily: _family,
    fontWeight: weight,
    fontSize: size,
    height: line / size,
    fontFeatures: _noLigatures,
  );

  static final titleXl = _s(FontWeight.w700, 22, 28);
  static final titleL = _s(FontWeight.w700, 20, 28);
  static final titleM = _s(FontWeight.w700, 18, 24);
  static final focusTitle = _s(FontWeight.w600, 17, 24);
  static final cardTitle = _s(FontWeight.w600, 15, 21);
  static final body = _s(FontWeight.w400, 14, 20);
  static final button = _s(FontWeight.w600, 14, 20);
  static final bodySmall = _s(FontWeight.w400, 13, 19);
  static final label = _s(FontWeight.w600, 12, 16);
  static final chip = _s(FontWeight.w600, 11, 14);
  static final nav = _s(FontWeight.w500, 10, 12);
}
