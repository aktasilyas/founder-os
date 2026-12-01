import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';
import 'package:go_router/go_router.dart';

/// Alt sayfanın altında kalan ekran: kapanmaması beklenir.
const belowKey = ValueKey('late-close-below');

/// Geç kapanma testleri için küçük uygulama (ALPHA-A3b): kök, üstüne açılmış
/// "alttaki" ekran, `/fikirler` ve `/fikir/:id`. Alt sayfa alttaki ekrandan
/// açılır; işlem geç biterse alttaki ekran yerinde kalmalıdır.
Future<void> pumpBelowScreen(
  WidgetTester t, {
  List<Override> overrides = const [],
}) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('root')),
        routes: [
          GoRoute(
            path: 'alttaki',
            builder: (_, _) =>
                const Scaffold(key: belowKey, body: Text('below')),
          ),
        ],
      ),
      GoRoute(
        path: '/fikirler',
        builder: (_, _) => const Scaffold(body: Text('ideas')),
      ),
      GoRoute(
        path: '/fikir/:id',
        builder: (_, s) =>
            Scaffold(body: Text('idea ${s.pathParameters['id']}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: buildAppTheme(),
      ),
    ),
  );
  await t.pumpAndSettle();
  router.go('/alttaki');
  await t.pumpAndSettle();
  expect(find.byKey(belowKey), findsOneWidget);
}

/// Alttaki ekranın bağlamı (alt sayfayı açmak için).
BuildContext belowContext(WidgetTester t) => t.element(find.byKey(belowKey));

/// Alt sayfayı dışarıdan kapatır (geri tuşu ya da sürükleme gibi) ve kapanış
/// animasyonunun ortasında durur: sayfa hâlâ `mounted`.
Future<void> closeMidAnimation(WidgetTester t, Type sheet) async {
  Navigator.of(t.element(find.byType(sheet))).pop();
  await t.pump(const Duration(milliseconds: 50));
  expect(find.byType(sheet), findsOneWidget);
  final state = t.state(find.byType(sheet));
  expect(state.mounted, isTrue);
  expect(ModalRoute.of(state.context)?.isCurrent, isFalse);
}

/// Alt sayfayı dışarıdan kapatır ve tamamen söker (`dispose`).
Future<void> closeFully(WidgetTester t, Type sheet) async {
  Navigator.of(t.element(find.byType(sheet))).pop();
  await t.pumpAndSettle();
  expect(find.byType(sheet), findsNothing);
}

/// Geç tamamlanmadan sonra: istisna yok, alt sayfa kapalı, alttaki ekran
/// yerinde ve en üstte.
void expectBelowIntact(WidgetTester t) {
  expect(t.takeException(), isNull);
  expect(find.byType(BottomSheet), findsNothing);
  expect(find.byKey(belowKey), findsOneWidget);
  expect(ModalRoute.of(belowContext(t))?.isCurrent, isTrue);
}
