// Fikir kanıtı deposu (ALPHA-A2): elle giriş ve kabul edilmiş araştırma
// dosyasından aktarım. Kanıt ve olay aynı işlemde yazılır.
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:founder_os/data/brief/drift_brief_repository.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/domain/brief/brief_decoding.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/common/clock.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/evidence/evidence_repository.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';

const _actor = 'user';

final class DriftEvidenceRepository implements EvidenceRepository {
  DriftEvidenceRepository(
    this._db, {
    required this._userId,
    required this._clock,
    String Function()? newId,
  }) : _newId = newId ?? const Uuid().v4;

  final AppDatabase _db;
  final String _userId;
  final Clock _clock;
  final String Function() _newId;

  // --- Okuma -----------------------------------------------------------------

  @override
  Stream<List<Evidence>> watchForIdea(String ideaId) => _db
      .customSelect(
        'SELECT * FROM idea_evidence WHERE owner_id = ?1 AND idea_id = ?2 '
        'ORDER BY created_at, rowid',
        variables: [Variable.withString(_userId), Variable.withString(ideaId)],
        readsFrom: {_db.ideaEvidence},
      )
      .map((row) => _toEvidence(_db.ideaEvidence.map(row.data)))
      .watch();

  @override
  Stream<Map<String, EvidenceSummary>> watchSummaries() =>
      (_db.select(
        _db.ideaEvidence,
      )..where((e) => e.ownerId.equals(_userId))).watch().map((rows) {
        final byIdea = <String, List<Evidence>>{};
        for (final r in rows) {
          (byIdea[r.ideaId] ??= []).add(_toEvidence(r));
        }
        return {
          for (final MapEntry(:key, :value) in byIdea.entries)
            key: summarize(value),
        };
      });

  /// Aktarılabilir dosya seçimi: `_hasAcceptedBrief` (fikir deposu) koşulu,
  /// yani bu turda (`created_at >= research_started_at`) kabul edilmiş,
  /// aynı sahip ve fikre ait `research_brief`. Birden çoksa en yeni
  /// `created_at`, eşitse `id`. [watchImportable] ve [importFromBrief] ikisi
  /// de bunu çağırır.
  Selectable<SuggestionRow> _importableBrief(String ideaId) => _db
      .customSelect(
        'SELECT s.* FROM suggestions s '
        'JOIN ideas i ON i.id = s.idea_id AND i.owner_id = s.owner_id '
        'WHERE s.owner_id = ?1 AND s.idea_id = ?2 AND s.kind = ?3 '
        'AND s.status = ?4 AND i.research_started_at IS NOT NULL '
        'AND s.created_at >= i.research_started_at '
        'ORDER BY s.created_at DESC, s.id DESC LIMIT 1',
        variables: [
          Variable.withString(_userId),
          Variable.withString(ideaId),
          Variable.withString(researchBriefKind),
          Variable.withString(BriefStatus.accepted.dbValue),
        ],
        readsFrom: {_db.suggestions, _db.ideas},
      )
      .map((row) => _db.suggestions.map(row.data));

  @override
  Stream<bool> watchImportable(String ideaId) =>
      _importableBrief(ideaId).watchSingleOrNull().map((r) => r != null);

  // --- Yazma -----------------------------------------------------------------

  @override
  Future<Evidence> addManual({
    required String ideaId,
    required Polarity polarity,
    required Strength strength,
    required String claim,
    required String sourceRef,
    required DateTime observedAt,
  }) async {
    final draft = EvidenceDraft(
      kind: EvidenceKind.manual,
      polarity: polarity,
      strength: strength,
      claim: claim,
      sourceRef: sourceRef,
      observedAt: observedAt,
    ).validated();
    return _db.transaction(() async {
      await _requireIdea(ideaId);
      final key = draft.dedupeKey;
      final existing = await _findByKey(ideaId, key);
      if (existing != null) {
        throw DuplicateEvidenceError(
          existing.id,
          EvidenceKind.fromJson(existing.kind),
          strengthFromJson(existing.strength),
        );
      }
      final at = _clock.now();
      final row = await _insert(ideaId, draft, key, at);
      await _log(ideaId, 'idea_evidence.added', {
        'evidenceId': row.id,
        'kind': draft.kind.json,
        'polarity': draft.polarity.json,
      }, at);
      return _toEvidence(row);
    });
  }

  @override
  Future<EvidenceImport> importFromBrief(String ideaId) =>
      _db.transaction(() async {
        await _requireIdea(ideaId);
        final brief = await _importableBrief(ideaId).getSingleOrNull();
        if (brief == null) throw await _noImportableBrief(ideaId);

        final drafts = evidenceFromBrief(
          decodeStoredBrief(_decodePayload(brief.payload)),
          brief.id,
        );
        final at = _clock.now();
        var added = 0;
        var skipped = 0;
        for (final raw in drafts) {
          final EvidenceDraft draft;
          try {
            draft = raw.validated();
          } on ValidationError {
            // Dosyada sınırı aşan ya da boş satır: kanıt olamaz, atlanır.
            skipped++;
            continue;
          }
          final key = draft.dedupeKey;
          if (await _findByKey(ideaId, key) != null) {
            skipped++;
            continue;
          }
          await _insert(ideaId, draft, key, at);
          added++;
        }
        if (added > 0) {
          await _log(ideaId, 'idea_evidence.imported', {
            'suggestionId': brief.id,
            'added': added,
            'skipped': skipped,
          }, at);
        }
        return (added: added, skipped: skipped);
      });

  // --- Yardımcılar -----------------------------------------------------------

  Future<void> _requireIdea(String ideaId) async {
    final row =
        await (_db.select(_db.ideas)
              ..where((i) => i.id.equals(ideaId) & i.ownerId.equals(_userId)))
            .getSingleOrNull();
    if (row == null) throw NotFoundError(ideaId);
  }

  /// Aktarılabilir dosya yoksa hata: fikrin en yeni dosyası (durumuyla);
  /// hiç dosya yoksa kimliksiz `expired`.
  Future<BriefStateError> _noImportableBrief(String ideaId) async {
    final latest =
        await (_db.select(_db.suggestions)
              ..where(
                (s) =>
                    s.ownerId.equals(_userId) &
                    s.ideaId.equals(ideaId) &
                    s.kind.equals(researchBriefKind),
              )
              ..orderBy([
                (s) => OrderingTerm.desc(s.createdAt),
                (s) => OrderingTerm.desc(s.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    return latest == null
        ? const BriefStateError('', BriefStatus.expired)
        : BriefStateError(latest.id, BriefStatus.fromDb(latest.status));
  }

  Future<IdeaEvidenceRow?> _findByKey(String ideaId, String key) =>
      (_db.select(_db.ideaEvidence)..where(
            (e) =>
                e.ownerId.equals(_userId) &
                e.ideaId.equals(ideaId) &
                e.dedupeKey.equals(key),
          ))
          .getSingleOrNull();

  Future<IdeaEvidenceRow> _insert(
    String ideaId,
    EvidenceDraft d,
    String key,
    DateTime at,
  ) => _db
      .into(_db.ideaEvidence)
      .insertReturning(
        IdeaEvidenceCompanion.insert(
          id: _newId(),
          ownerId: _userId,
          ideaId: ideaId,
          kind: d.kind.json,
          polarity: d.polarity.json,
          strength: d.strength.json,
          claim: d.claim,
          sourceRef: d.sourceRef,
          observedAt: d.observedAt,
          briefSuggestionId: Value(d.briefSuggestionId),
          dedupeKey: key,
          createdAt: at,
        ),
      );

  Future<void> _log(
    String ideaId,
    String type,
    Map<String, Object?> payload,
    DateTime at,
  ) => _db
      .into(_db.events)
      .insert(
        EventsCompanion.insert(
          ownerId: _userId,
          ideaId: Value(ideaId),
          actor: _actor,
          type: type,
          payload: Value(jsonEncode(payload)),
          createdAt: at,
        ),
      );

  Evidence _toEvidence(IdeaEvidenceRow r) => Evidence(
    id: r.id,
    ideaId: r.ideaId,
    kind: EvidenceKind.fromJson(r.kind),
    polarity: Polarity.fromJson(r.polarity),
    strength: strengthFromJson(r.strength),
    claim: r.claim,
    sourceRef: r.sourceRef,
    observedAt: r.observedAt,
    briefSuggestionId: r.briefSuggestionId,
    createdAt: r.createdAt,
  );
}

/// Bozuk JSON metni boş nesne sayılır; `decodeStoredBrief` boş alanlarla döner.
Object? _decodePayload(String payload) {
  try {
    return jsonDecode(payload);
  } on FormatException {
    return null;
  }
}
