import 'package:flutter/foundation.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';

/// Eylem hatasının kullanıcıya gösterilecek metni; sessiz hatalarda
/// (`Unauthorized`, `NotConfigured`) null. [scope] hata ayıklama kaydı içindir.
String? actionFailureText(
  AppLocalizations l,
  TeamFailure failure,
  String scope,
) {
  if (failure is Unexpected && kDebugMode) {
    debugPrint('$scope: ${failure.code}');
  }
  return switch (failure) {
    Unreachable() => l.bridgeUnreachableHint,
    Rejected(:final message) => message,
    Unexpected(:final code) => l.unexpectedError(code),
    Unauthorized() || NotConfigured() => null,
  };
}
