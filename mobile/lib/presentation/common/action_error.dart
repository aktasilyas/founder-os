import 'package:flutter/foundation.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';

/// Bir eylemin (ya da yüklemenin) bıraktığı sorun. Detay, yakalama ve karar
/// ekranları hatayı yalnızca bu tek eşlemeyle yorumlar:
/// `StaleIssue` -> `StaleNotice` ("Yenile"), `NotFoundIssue` -> `/fikirler`,
/// `UnexpectedIssue` -> `LoadFailure` ("Yenile").
@immutable
sealed class ActionIssue {
  const ActionIssue();
}

/// Görülen durum artık geçerli değil.
final class StaleIssue extends ActionIssue {
  const StaleIssue();

  @override
  bool operator ==(Object other) => other is StaleIssue;

  @override
  int get hashCode => (StaleIssue).hashCode;
}

/// Fikir yok ya da başka kullanıcıya ait.
final class NotFoundIssue extends ActionIssue {
  const NotFoundIssue();

  @override
  bool operator ==(Object other) => other is NotFoundIssue;

  @override
  int get hashCode => (NotFoundIssue).hashCode;
}

/// Beklenmeyen hata; `code` çağıranın kodudur ("Bir şey ters gitti (kod)"),
/// `error` yalnızca debug günlüğü içindir ve eşitliğe girmez.
final class UnexpectedIssue extends ActionIssue {
  const UnexpectedIssue(this.code, {this.error});

  final String code;
  final Object? error;

  @override
  bool operator ==(Object other) =>
      other is UnexpectedIssue && other.code == code;

  @override
  int get hashCode => Object.hash(UnexpectedIssue, code);
}

/// Tek hata eşlemesi: `InvalidTransitionError`, `StaleStateError`,
/// `BriefStateError` (dosya artık bekleyen değil) ve `HypothesisStateError`
/// (fikir artık GO değil) -> `StaleIssue`; `NotFoundError` ->
/// `NotFoundIssue`; diğer her şey (`Error` türleri dahil) ->
/// `UnexpectedIssue(code)`.
ActionIssue mapActionError(Object error, {String code = 'unexpected'}) =>
    switch (error) {
      InvalidTransitionError() ||
      StaleStateError() ||
      BriefStateError() ||
      HypothesisStateError() => const StaleIssue(),
      NotFoundError() => const NotFoundIssue(),
      _ => UnexpectedIssue(code, error: error),
    };
