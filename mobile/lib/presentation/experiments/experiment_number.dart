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
