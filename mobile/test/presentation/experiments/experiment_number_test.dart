import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/presentation/experiments/experiment_number.dart';

void main() {
  test('parseExperimentValue: tam ve virgüllü sayıyı okur', () {
    const cases = <String, double>{
      '20': 20,
      '0': 0,
      '-5': -5,
      '12,5': 12.5,
      '-12,5': -12.5,
      '0,1': 0.1,
      '007': 7,
      ' 20 ': 20,
      '1000000000000000': 1e15,
      '-1000000000000000': -1e15,
    };
    for (final MapEntry(key: text, value: expected) in cases.entries) {
      expect(parseExperimentValue(text), expected, reason: '"$text"');
    }
  });

  test('parseExperimentValue: başka biçim ve sınır dışı değer null', () {
    final cases = <String>[
      '',
      '   ',
      '1.000',
      '12.5',
      '1.000,5',
      '1 000',
      ',5',
      '5,',
      '1,2,3',
      '+5',
      '--5',
      '-',
      '1e3',
      '%5',
      '5 TL',
      '5\n6',
      'NaN',
      'Infinity',
      '٣',
      '1000000000000001',
      '-1000000000000001',
      '9' * 400,
    ];
    for (final text in cases) {
      expect(parseExperimentValue(text), isNull, reason: '"$text"');
    }
  });

  test('parseExperimentValue: eksi sıfır düz sıfır döner', () {
    for (final text in ['-0', '-0,0']) {
      final value = parseExperimentValue(text);
      expect(value, 0, reason: text);
      expect(value!.isNegative, isFalse, reason: text);
    }
  });

  test('formatExperimentValue: kesin yazar; geri okunan sayı aynıdır', () {
    const cases = <(double, String)>[
      (0, '0'),
      (10.0, '10'),
      (100, '100'),
      (12.5, '12,5'),
      (0.1, '0,1'),
      (-0.1, '-0,1'),
      (1e15, '1000000000000000'),
      (-1e15, '-1000000000000000'),
      (1e-7, '0,0000001'),
      (-1.25e-7, '-0,000000125'),
      (123456789.125, '123456789,125'),
    ];
    for (final (value, expected) in cases) {
      final text = formatExperimentValue(value);
      expect(text, expected, reason: '$value');
      expect(parseExperimentValue(text), value, reason: text);
    }
  });

  test('formatExperimentValue: eksi sıfır "0" yazılır', () {
    expect(formatExperimentValue(-0.0), '0');
  });
}
