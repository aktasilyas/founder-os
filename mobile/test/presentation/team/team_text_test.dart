import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/team_text.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));
  final now = DateTime.utc(2026, 11, 25, 15);

  test('göreli zamanda sayı ile birim arasında bölünmez boşluk', () {
    expect(
      agoText(l, now.subtract(const Duration(minutes: 3)), now),
      '3 dk önce',
    );
    expect(
      agoText(l, now.subtract(const Duration(hours: 2)), now),
      '2 sa önce',
    );
    expect(
      agoText(l, now.subtract(const Duration(days: 4)), now),
      '4 gün önce',
    );
    expect(agoText(l, now, now), l.teamAgoNow);
  });
}
