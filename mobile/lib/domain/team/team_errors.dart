/// Köprü isteğinin başarısızlık nedenleri. Belirteç ya da ham gövde taşımaz.
sealed class TeamFailure {
  const TeamFailure();
}

/// Ağ yok, zaman aşımı ya da köprü kapalı.
final class Unreachable extends TeamFailure {
  const Unreachable();
}

/// `401`: belirteç yok, geçersiz ya da silinmiş.
final class Unauthorized extends TeamFailure {
  const Unauthorized();
}

/// Köprü adresi ya da belirteç henüz girilmedi.
final class NotConfigured extends TeamFailure {
  const NotConfigured();
}

/// Köprü isteği kuralla reddetti (`400`/`409`). [message] köprünün Türkçe
/// iletisidir; sınır aşımında [rule] `activeProjects` ve [activeNames] dolu gelir.
/// Fikirden zaten proje açılmışsa [rule] `ideaHasProject` ve [projectId] o
/// projenin kimliğidir (köprü göndermezse null).
final class Rejected extends TeamFailure {
  const Rejected(
    this.message, {
    this.rule,
    this.activeNames = const [],
    this.projectId,
  });

  final String message;
  final String? rule;
  final List<String> activeNames;
  final String? projectId;
}

/// Beklenmeyen yanıt; [code] durum kodu ya da kısa bir etikettir.
final class Unexpected extends TeamFailure {
  const Unexpected(this.code);

  final String code;
}

class TeamException implements Exception {
  const TeamException(this.failure);

  final TeamFailure failure;

  @override
  String toString() =>
      'TeamException(${switch (failure) {
        Unreachable() => 'unreachable',
        Unauthorized() => 'unauthorized',
        NotConfigured() => 'notConfigured',
        Rejected() => 'rejected',
        Unexpected(:final code) => 'unexpected:$code',
      }})';
}
