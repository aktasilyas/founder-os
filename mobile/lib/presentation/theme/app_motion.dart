import 'package:flutter/widgets.dart';

/// Hareket: yalnızca durum değişikliğini gösterirken; 200 ms, ease-out.
abstract final class AppMotion {
  static const standard = Duration(milliseconds: 200);
  static const curve = Curves.easeOut;

  /// Sistem "hareketi azalt" diyorsa süre sıfırdır.
  static Duration of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : standard;
}
