import 'package:founder_os/domain/experiments/experiment.dart';

final RegExp _number = RegExp(r'^-?[0-9]+(,[0-9]+)?$');

/// Kullanıcının yazdığı sayı: tam ya da virgüllü ondalık ("12,5"). Nokta,
/// binlik ayırıcı ve başka her biçim null döner; sınır [isExperimentValue].
double? parseExperimentValue(String text) {
  final t = text.trim();
  if (!_number.hasMatch(t)) return null;
  final value = double.parse(t.replaceFirst(',', '.'));
  if (!isExperimentValue(value)) return null;
  // "-0" eksi sıfır olarak saklanmaz.
  return value == 0 ? 0 : value;
}

/// Sayının ekrandaki yazımı ("12,5"); [parseExperimentValue]'nun tersi.
/// Yuvarlama, binlik ayırıcı, üs gösterimi ve sondaki ",0" yoktur.
String formatExperimentValue(double value) {
  if (value == 0) return '0';
  // toString en kısa kesin yazımdır; küçük ve büyük sayıda üslüdür ("1e-7").
  final parts = value.abs().toString().split('e');
  final mantissa = parts.first.split('.');
  final fraction = mantissa.length == 1 || mantissa.last == '0'
      ? ''
      : mantissa.last;
  final exponent = parts.length == 1 ? 0 : int.parse(parts.last);

  var digits = mantissa.first + fraction;
  var point = mantissa.first.length + exponent;
  if (point < 1) {
    digits = '0' * (1 - point) + digits;
    point = 1;
  }
  digits = digits.padRight(point, '0');
  final decimals = digits.substring(point);
  return '${value < 0 ? '-' : ''}${digits.substring(0, point)}'
      '${decimals.isEmpty ? '' : ',$decimals'}';
}
