import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/share_listener.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';

/// Uygulama kökü: tema, Türkçe yerel ayar, router ve gelen paylaşım
/// dinleyicisi (`ShareListener`, yalnız burada ve bir kez).
class FounderOsApp extends ConsumerWidget {
  const FounderOsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: buildAppTheme(),
      routerConfig: router,
      builder: (context, child) => ShareListener(
        router: router,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
