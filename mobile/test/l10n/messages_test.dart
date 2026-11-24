import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/ideas/violation.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/violation_text.dart';

void main() {
  test('kural metinleri', () {
    final l = lookupAppLocalizations(const Locale('tr'));
    expect(
      violationMessage(l, const K1Violation('x')),
      'Araştırmada zaten bir fikir var. Önce onu karara bağla.',
    );
    expect(
      violationMessage(l, const K2Violation(2)),
      'İki aktif proje var. Yeni proje için birini duraklat.',
    );
    expect(
      violationMessage(l, const K3Violation()),
      'Kabul edilmiş araştırma dosyası yok. Go kararı araştırmaya dayanmalı.',
    );
    expect(
      violationMessage(l, const K4Violation(21)),
      'Bu fikir havuzda yeni. 21 saat sonra araştırmaya alınabilir.',
    );
    expect(
      violationMessage(l, const K5Violation('p', 8)),
      'Aktif bir projede 8 gündür kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.',
    );
    expect(
      violationMessage(l, const K5Violation('p', null)),
      'Aktif bir projede hiç kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.',
    );
  });

  test('alan hataları web ile aynı', () {
    final l = lookupAppLocalizations(const Locale('tr'));
    expect(l.fieldErrorTitle, 'Başlık 1-120 karakter olmalı.');
    expect(l.fieldErrorRationale, 'Gerekçe boş olamaz.');
    expect(l.fieldErrorRejected, 'Go kararında reddedilen alternatifi yaz.');
    expect(l.fieldErrorReason, 'Gerekçe boş olamaz.');
  });
}
