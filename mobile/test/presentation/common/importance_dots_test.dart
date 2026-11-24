import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/presentation/common/importance_dots.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('önem noktaları ekran okuyucuya metin verir', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, const ImportanceDots(Importance.high));
    expect(find.bySemanticsLabel('Önem: yüksek'), findsOneWidget);
    handle.dispose();
  });
}
