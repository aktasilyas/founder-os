import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'package:founder_os/domain/brief/brief_validation.dart';
import 'package:founder_os/domain/brief/research_brief.dart';

/// Öneri satırının durumu (`suggestions.status`).
enum BriefStatus {
  pending,
  accepted,
  rejected,
  expired;

  String get dbValue => name;

  static BriefStatus fromDb(String value) =>
      values.firstWhere((s) => s.dbValue == value);
}

/// Dosyanın uygulamaya geliş yolu; kayıt `source` değerinin sonunda durur.
enum ImportVia {
  clipboard,
  file,
  share;

  /// Ajanın kim olduğunu bilmiyoruz: `agent:unknown via <yol>`.
  String get source => '$agentUnknown via $name';

  /// `source` metninden yol; tanınmazsa null.
  static ImportVia? fromSource(String source) {
    for (final v in values) {
      if (source == v.source) return v;
    }
    return null;
  }
}

const agentUnknown = 'agent:unknown';

/// Bir araştırma dosyası kaydı.
@immutable
final class BriefRecord {
  const BriefRecord({
    required this.id,
    required this.ideaId,
    required this.status,
    required this.source,
    required this.via,
    required this.brief,
    required this.createdAt,
    required this.resolvedAt,
    required this.rejectReason,
  });

  final String id;
  final String ideaId;
  final BriefStatus status;
  final String source;
  final ImportVia? via;
  final ResearchBrief brief;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  /// Yalnız reddedilmiş dosyada; `brief.rejected` olayının gerekçesi.
  final String? rejectReason;

  @override
  String toString() => 'BriefRecord($id, $ideaId, ${status.name})';
}

@immutable
sealed class SubmitResult {
  const SubmitResult();
}

/// Kaydedildi; dosya [ideaId] fikrine yazıldı (açık ekrandaki fikir olmayabilir).
final class Submitted extends SubmitResult {
  const Submitted(this.suggestionId, this.ideaId);

  final String suggestionId;
  final String ideaId;

  @override
  String toString() => 'Submitted($suggestionId, $ideaId)';
}

/// Şema ya da iş kuralı hatası; hiçbir şey yazılmadı.
final class SubmitRejected extends SubmitResult {
  const SubmitRejected(this.issues);

  final List<BriefIssue> issues;

  @override
  bool operator ==(Object other) =>
      other is SubmitRejected &&
      const ListEquality<BriefIssue>().equals(other.issues, issues);

  @override
  int get hashCode => const ListEquality<BriefIssue>().hash(issues);

  @override
  String toString() => 'SubmitRejected($issues)';
}

/// Araştırma dosyası deposu (web: `src/services/briefs.ts`). Ajan verisi
/// yalnız `pending` öneri olarak yazılır; kabul ve ret kullanıcıdan gelir (K7).
///
/// Hatalar: `NotFoundError`, `BriefStateError`, `ValidationError`
/// (`idea_errors.dart`).
abstract interface class BriefRepository {
  /// Önce şema, sonra araştırmadaki fikirlere göre iş kuralları. Geçerse aynı
  /// fikrin bekleyen dosyaları `expired` olur, yenisi `pending` yazılır.
  Future<SubmitResult> submit(Object? json, {required ImportVia via});

  /// Bu araştırma turundaki (`created_at >= research_started_at`) en yeni
  /// dosya; fikir araştırmada değilse son turun en yeni dosyası; yoksa null.
  Stream<BriefRecord?> watchCurrent(String ideaId);

  Future<BriefRecord?> current(String ideaId);

  Future<BriefRecord> accept(String suggestionId);

  /// [reason] kırpılır; boşsa `ValidationError(IdeaField.reason)`.
  Future<BriefRecord> reject(String suggestionId, {required String reason});
}
