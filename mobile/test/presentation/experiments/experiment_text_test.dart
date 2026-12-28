import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  test('directionText: iki yönün ikisi Türkçe yazılır', () {
    expect(
      {for (final d in Direction.values) d: directionText(l, d)},
      {Direction.higherIsBetter: 'Yüksek', Direction.lowerIsBetter: 'Düşük'},
    );
  });

  test('deney açma metinleri', () {
    final cases = <(String, String)>[
      (l.experimentSheetTitle, 'Deney aç'),
      (l.experimentMethodLabel, 'Yöntem'),
      (l.experimentMethodHint, 'Nasıl deneyeceksin?'),
      (l.experimentMetricLabel, 'Ölçüt'),
      (l.experimentMetricHint, 'Neyi sayacaksın?'),
      (l.experimentUnitLabel, 'Birim'),
      (l.experimentUnitHint, 'kişi, TL, %'),
      (l.experimentDirectionLegend, 'Hangisi iyi?'),
      (l.experimentSuccessLabel, 'Başarı eşiği'),
      (l.experimentStopLabel, 'Bırakma eşiği'),
      (l.experimentDeadlineLabel, 'Son gün'),
      (l.experimentDeadlinePick, 'Gün seç'),
      (
        l.experimentImmutable,
        'Ölçüt, eşikler ve son gün kaydedilince değişmez.',
      ),
      (l.experimentSubmit, 'Deneyi başlat'),
      (
        l.experimentTextInvalid(
          l.experimentMethodLabel,
          experimentMethodMaxLength,
        ),
        'Yöntem 1–280 karakter olmalı; denetim karakteri içeremez.',
      ),
      (
        l.experimentTextInvalid(l.experimentUnitLabel, experimentUnitMaxLength),
        'Birim 1–40 karakter olmalı; denetim karakteri içeremez.',
      ),
      (
        l.experimentNumberInvalid,
        'Geçerli bir sayı yaz; ondalık için virgül kullan, nokta kullanma.',
      ),
      (l.experimentStopInvalid, 'Bırakma eşiği başarı eşiğinden kötü olmalı.'),
      (l.experimentDeadlineInvalid, 'Son gün bugünden önce olamaz.'),
    ];
    for (final (actual, expected) in cases) {
      expect(actual, expected);
    }
  });
}
