import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/app.dart';

void main() {
  testWidgets('uygulama açılır ve adını gösterir', (tester) async {
    await tester.pumpWidget(const FounderOsApp());
    await tester.pumpAndSettle();
    expect(find.text('Founder OS'), findsOneWidget);
  });
}
