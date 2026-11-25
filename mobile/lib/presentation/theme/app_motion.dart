import 'package:flutter/widgets.dart';

/// Hareket: yalnızca durum değişikliğini gösterirken; 200 ms, ease-out.
abstract final class AppMotion {
  static const standard = Duration(milliseconds: 200);
  static const curve = Curves.easeOut;

  /// Ofis sahnesinde çalışan karakterin döngüsü (§15.7): 2 birim dikey,
  /// bir tur 1200 ms. Başka hiçbir yerde döngü yoktur.
  static const officeBob = Duration(milliseconds: 1200);
  static const officeBobDistance = 2.0;

  /// Sistem "hareketi azalt" diyorsa süre sıfırdır.
  static Duration of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : standard;
}
