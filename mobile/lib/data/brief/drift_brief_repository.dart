// Araştırma dosyası deposu (web: src/services/briefs.ts): ajan önerisini
// doğrular, `suggestions` tablosuna `pending` yazar; kabul ve ret yalnızca
// kullanıcıdan gelir (K7).
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/domain/brief/brief_decoding.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/brief_validation.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/common/clock.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

/// `suggestions.kind` değeri.
const researchBriefKind = 'research_brief';

final class DriftBriefRepository implements BriefRepository {
  DriftBriefRepository(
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

  /// Tur kuralı: fikrin `research_started_at` anından sonra gelen en yeni
  /// dosya. Araştırma başlamamışsa (hiç tur yoksa) bütün dosyalar sayılır.
  Selectable<SuggestionRow> _currentQuery(String ideaId) => _db
      .customSelect(
        'SELECT s.* FROM suggestions s '
        'JOIN ideas i ON i.id = s.idea_id AND i.owner_id = s.owner_id '
        'WHERE s.owner_id = ?1 AND s.idea_id = ?2 AND s.kind = ?3 '
        'AND (i.research_started_at IS NULL '
        'OR s.created_at >= i.research_started_at) '
        'ORDER BY s.created_at DESC, s.rowid DESC LIMIT 1',
        variables: [
          Variable.withString(_userId),
          Variable.withString(ideaId),
          Variable.withString(researchBriefKind),
        ],
        readsFrom: {_db.suggestions, _db.ideas},
      )
      .map((row) => _db.suggestions.map(row.data));

  @override
  Stream<BriefRecord?> watchCurrent(String ideaId) =>
      _currentQuery(ideaId)
          .watchSingleOrNull()
          .asyncMap((r) => r == null ? null : _toRecord(r));

  @override
  Future<BriefRecord?> current(String ideaId) async {
    final row = await _currentQuery(ideaId).getSingleOrNull();
    return row == null ? null : _toRecord(row);
  }

  Future<SuggestionRow> _find(String suggestionId) async {
    final row =
        await (_db.select(_db.suggestions)..where(
              (s) =>
                  s.id.equals(suggestionId) &
                  s.ownerId.equals(_userId) &
                  s.kind.equals(researchBriefKind),
            ))
            .getSingleOrNull();
    if (row == null) throw NotFoundError(suggestionId);
    return row;
  }

  /// Reddedilmiş dosyanın gerekçesi (olay kaydından); reddedilmemişse null.
  Future<String?> _rejectReason(SuggestionRow row) async {
    if (row.status != BriefStatus.rejected.dbValue) return null;
    final events =
        await (_db.select(_db.events)..where(
              (e) =>
                  e.ownerId.equals(_userId) &
                  e.ideaId.equals(row.ideaId!) &
                  e.type.equals('brief.rejected'),
            ))
            .get();
    for (final e in events) {
      final payload = jsonDecode(e.payload);
      if (payload is Map && payload['suggestionId'] == row.id) {
        return payload['reason'] as String?;
      }
    }
    return null;
  }

  // --- Yazma -----------------------------------------------------------------

  @override
  Future<SubmitResult> submit(Object? json, {required ImportVia via}) async {
    final parsed = parseBrief(json);
    final ResearchBrief brief;
    switch (parsed) {
      case BriefInvalid(:final issues):
        return SubmitRejected(issues);
      case BriefParsed(brief: final b):
        brief = b;
    }
    return _db.transaction(() async {
      final researching =
          await (_db.select(_db.ideas)..where(
                (i) =>
                    i.ownerId.equals(_userId) &
                    i.status.equals(IdeaStatus.researching.dbValue),
              ))
              .map((i) => i.id)
              .get();
      final issues = validateBrief(brief, researching);
      if (issues.isNotEmpty) return SubmitRejected(issues);

      final ideaId = brief.ideaId;
      final source = via.source;
      final at = _clock.now();
      await expirePendingBriefs(_db, _userId, ideaId, at);
      final suggestionId = _newId();
      await _db
          .into(_db.suggestions)
          .insert(
            SuggestionsCompanion.insert(
              id: suggestionId,
              ownerId: _userId,
              ideaId: Value(ideaId),
              kind: researchBriefKind,
              payload: jsonEncode(brief.toJson()),
              source: source,
              createdAt: at,
            ),
          );
      await _log(ideaId, 'agent', 'brief.submitted', {
        'suggestionId': suggestionId,
        'source': source,
      }, at);
      return Submitted(suggestionId, ideaId);
    });
  }

  @override
  Future<BriefRecord> accept(String suggestionId) => _resolve(
    suggestionId,
    BriefStatus.accepted,
    'brief.accepted',
    {'suggestionId': suggestionId},
  );

  @override
  Future<BriefRecord> reject(String suggestionId, {required String reason}) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      return Future.error(const ValidationError(IdeaField.reason));
    }
    return _resolve(suggestionId, BriefStatus.rejected, 'brief.rejected', {
      'suggestionId': suggestionId,
      'reason': trimmed,
    });
  }

  /// Yalnız `pending` satırı çözer; satır bu arada değişmişse BriefStateError.
  Future<BriefRecord> _resolve(
    String suggestionId,
    BriefStatus status,
    String type,
    Map<String, Object?> payload,
  ) => _db.transaction(() async {
    final read = await _find(suggestionId);
    final at = _clock.now();
    final rows =
        await (_db.update(_db.suggestions)..where(
              (s) =>
                  s.id.equals(suggestionId) &
                  s.ownerId.equals(_userId) &
                  s.status.equals(BriefStatus.pending.dbValue),
            ))
            .writeReturning(
              SuggestionsCompanion(
                status: Value(status.dbValue),
                resolvedAt: Value(at),
              ),
            );
    if (rows.isEmpty) {
      throw BriefStateError(suggestionId, BriefStatus.fromDb(read.status));
    }
    await _log(read.ideaId!, 'user', type, payload, at);
    return _toRecord(rows.single);
  });

  // --- Yardımcılar -----------------------------------------------------------

  Future<void> _log(
    String ideaId,
    String actor,
    String type,
    Map<String, Object?> payload,
    DateTime at,
  ) => _db
      .into(_db.events)
      .insert(
        EventsCompanion.insert(
          ownerId: _userId,
          ideaId: Value(ideaId),
          actor: actor,
          type: type,
          payload: Value(jsonEncode(payload)),
          createdAt: at,
        ),
      );

  /// Saklanmış dosya yeniden doğrulanmaz (`parseBrief` yalnız içe almada):
  /// kurallar sürümle sıkılaşsa da telefondaki dosya her zaman açılır.
  Future<BriefRecord> _toRecord(SuggestionRow r) async {
    return BriefRecord(
      id: r.id,
      ideaId: r.ideaId!,
      status: BriefStatus.fromDb(r.status),
      source: r.source,
      via: ImportVia.fromSource(r.source),
      brief: decodeStoredBrief(_decodePayload(r.payload)),
      createdAt: r.createdAt,
      resolvedAt: r.resolvedAt,
      rejectReason: await _rejectReason(r),
    );
  }
}

/// Bozuk JSON metni boş nesne sayılır; `decodeStoredBrief` boş alanlarla döner.
Object? _decodePayload(String payload) {
  try {
    return jsonDecode(payload);
  } on FormatException {
    return null;
  }
}

/// Fikrin bekleyen dosyalarını `expired` yapar. Çağıranın transaction'ı
/// içinde çalışır (gönderim ve fikir kararı).
Future<void> expirePendingBriefs(
  AppDatabase db,
  String userId,
  String ideaId,
  DateTime at,
) =>
    (db.update(db.suggestions)..where(
          (s) =>
              s.ownerId.equals(userId) &
              s.ideaId.equals(ideaId) &
              s.kind.equals(researchBriefKind) &
              s.status.equals(BriefStatus.pending.dbValue),
        ))
        .write(
          SuggestionsCompanion(
            status: Value(BriefStatus.expired.dbValue),
            resolvedAt: Value(at),
          ),
        );
