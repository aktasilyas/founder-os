import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';

/// Widget'ı tema, Türkçe yerel ayar ve Riverpod ile sarıp çizer.
Future<void> pumpApp(
  WidgetTester t,
  Widget child, {
  List<Override> overrides = const [],
}) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: buildAppTheme(),
        home: Scaffold(body: child),
      ),
    ),
  );
  await t.pumpAndSettle();
}
