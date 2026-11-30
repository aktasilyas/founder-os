// Fikir deposu (web: src/services/ideas.ts): kuralları domain'den alır, durumu
// ve olay kaydını tek transaction'da yazar.
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:founder_os/data/brief/drift_brief_repository.dart';
import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/data/db/converters.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/common/clock.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/gate.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_rules.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/violation.dart';

const _actor = 'user';
const _decisionCategory = 'idea';
const _decisionQuestion = 'Bu fikir yapılmalı mı?';
const _accepted = 'accepted';
const _superseded = 'superseded';

final class DriftIdeaRepository implements IdeaRepository {
  DriftIdeaRepository(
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

  SimpleSelectStatement<Ideas, IdeaRow> _ownedIdeas() =>
      _db.select(_db.ideas)..where((i) => i.ownerId.equals(_userId));

  Future<IdeaRow> _find(String ideaId) async {
    final row =
        await (_db.select(_db.ideas)
              ..where((i) => i.id.equals(ideaId) & i.ownerId.equals(_userId)))
            .getSingleOrNull();
    if (row == null) throw NotFoundError(ideaId);
    return row;
  }

  @override
  Future<IdeaLists> lists() async => _partition(await _ownedIdeas().get());

  @override
  Stream<IdeaLists> watchLists() => _ownedIdeas().watch().map(_partition);

  @override
  Stream<Idea?> watchIdea(String id) =>
      (_db.select(_db.ideas)
            ..where((i) => i.id.equals(id) & i.ownerId.equals(_userId)))
          .watchSingleOrNull()
          .map((r) => r == null ? null : _toIdea(r));

  @override
  Stream<List<IdeaEvent>> watchHistory(String ideaId) =>
      (_db.select(_db.events)
            ..where((e) => e.ideaId.equals(ideaId) & e.ownerId.equals(_userId))
            ..orderBy([(e) => OrderingTerm.asc(e.id)]))
          .watch()
          .map((rows) => rows.map(_toEvent).toList());

  @override
  Stream<IdeaDecision?> watchDecision(String ideaId) =>
      (_db.select(_db.decisions)..where(
            (d) =>
                d.ideaId.equals(ideaId) &
                d.ownerId.equals(_userId) &
                d.status.equals(_accepted),
          ))
          .watchSingleOrNull()
          .map((r) => r == null ? null : _toDecision(r));

  // --- Yazma -----------------------------------------------------------------

  @override
  Future<Idea> capture({
    required String title,
    String pitch = '',
    required Importance importance,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty || trimmed.length > ideaTitleMaxLength) {
      throw const ValidationError(IdeaField.title);
    }
    return _db.transaction(() async {
      final at = _clock.now();
      final row = await _db
          .into(_db.ideas)
          .insertReturning(
            IdeasCompanion.insert(
              id: _newId(),
              ownerId: _userId,
              title: trimmed,
              pitch: Value(pitch.trim()),
              importance: importance.value,
              createdAt: at,
              pooledAt: at,
            ),
          );
      await _log(row.id, 'idea.captured', {
        'title': trimmed,
        'importance': importance.value,
      }, at);
      return _toIdea(row);
    });
  }

  @override
  Future<Idea> setImportance(String ideaId, Importance importance) =>
      _db.transaction(() async {
        final idea = await _find(ideaId);
        final at = _clock.now();
        final row = await _guardedUpdate(
          idea,
          IdeasCompanion(importance: Value(importance.value)),
        );
        await _log(ideaId, 'idea.importance_set', {
          'importance': importance.value,
        }, at);
        return _toIdea(row);
      });

  @override
  Future<GateOutcome> startResearch(
    String ideaId, {
    String? overrideReason,
    IdeaStatus? expectedStatus,
  }) => _db.transaction(() async {
    final idea = await _find(ideaId);
    final next = _transitionOrThrow(
      idea,
      IdeaAction.startResearch,
      expectedStatus,
    );
    final all = await _ownedIdeas().get();
    final at = _clock.now();
    final gate = canStartResearch(
      _fact(idea),
      all.map(_fact).toList(),
      // Projeler M3'te gelir; o zamana kadar aktif proje yoktur.
      const <ActiveProjectFact>[],
      at,
      overrideReason: overrideReason,
    );
    final List<Violation> overridden;
    switch (gate) {
      case GateBlocked(:final violations):
        return Blocked(violations);
      case GatePassed(overridden: final o):
        overridden = o;
    }
    final row = await _guardedUpdate(
      idea,
      IdeasCompanion(status: Value(next.dbValue), researchStartedAt: Value(at)),
    );
    await _log(ideaId, 'research.started', const {}, at);
    await _logOverrides(ideaId, overridden, overrideReason, at);
    return Applied(_toIdea(row), overridden);
  });

  @override
  Future<GateOutcome> decide(
    String ideaId, {
    required Verdict verdict,
    required String rationale,
    String? rejectedAlternative,
    DateTime? revisitAt,
    String? overrideReason,
    IdeaStatus? expectedStatus,
  }) => _db.transaction(() async {
    final idea = await _find(ideaId);
    final why = rationale.trim();
    if (why.isEmpty) throw const ValidationError(IdeaField.rationale);
    final alt = rejectedAlternative?.trim();
    if (verdict == Verdict.go && (alt == null || alt.isEmpty)) {
      throw const ValidationError(IdeaField.rejectedAlternative);
    }
    final next = _transitionOrThrow(idea, verdict.action, expectedStatus);

    // Kanıt özeti aynı işlemde ve aynı sahiple okunur; karar olayına yazılır.
    final evidence = await _evidenceSummary(ideaId);
    var overridden = const <Violation>[];
    if (verdict == Verdict.go) {
      final gate = canDecideGo(
        await _hasAcceptedBrief(idea),
        hasSupportingEvidence: evidence.supports > 0,
        overrideReason: overrideReason,
      );
      switch (gate) {
        case GateBlocked(:final violations):
          return Blocked(violations);
        case GatePassed(overridden: final o):
          overridden = o;
      }
    }

    final at = _clock.now();
    final previous =
        await (_db.select(_db.decisions)..where(
              (d) =>
                  d.ideaId.equals(ideaId) &
                  d.ownerId.equals(_userId) &
                  d.status.equals(_accepted),
            ))
            .map((d) => d.id)
            .get();
    final decisionId = _newId();
    await _db
        .into(_db.decisions)
        .insert(
          DecisionsCompanion.insert(
            id: decisionId,
            ownerId: _userId,
            ideaId: Value(ideaId),
            category: _decisionCategory,
            question: _decisionQuestion,
            choice: verdict.dbValue,
            rationale: why,
            alternatives: Value(
              jsonEncode(
                alt == null || alt.isEmpty
                    ? const <Object>[]
                    : [
                        {'name': alt},
                      ],
              ),
            ),
            decidedAt: at,
          ),
        );
    if (previous.isNotEmpty) {
      await (_db.update(
        _db.decisions,
      )..where((d) => d.id.isIn(previous) & d.ownerId.equals(_userId))).write(
        DecisionsCompanion(
          status: const Value(_superseded),
          supersededBy: Value(decisionId),
        ),
      );
    }
    final row = await _guardedUpdate(
      idea,
      IdeasCompanion(
        status: Value(next.dbValue),
        decidedAt: Value(at),
        revisitAt: Value(verdict == Verdict.parked ? revisitAt : null),
      ),
    );
    // Karar verilince bekleyen araştırma dosyası artık kabul edilemez.
    await expirePendingBriefs(_db, _userId, ideaId, at);
    await _log(ideaId, 'idea.decided', {
      'verdict': verdict.dbValue,
      'decisionId': decisionId,
      'evidence': {
        'supports': evidence.supports,
        'contradicts': evidence.contradicts,
        'score': evidence.score,
      },
    }, at);
    await _logOverrides(ideaId, overridden, overrideReason, at);
    return Applied(_toIdea(row), overridden);
  });

  @override
  Future<Idea> reopen(
    String ideaId, {
    required String reason,
    IdeaStatus? expectedStatus,
  }) => _db.transaction(() async {
    final idea = await _find(ideaId);
    final trimmed = reason.trim();
    if (trimmed.isEmpty) throw const ValidationError(IdeaField.reason);
    final next = _transitionOrThrow(idea, IdeaAction.reopen, expectedStatus);
    final at = _clock.now();
    final row = await _guardedUpdate(
      idea,
      IdeasCompanion(
        status: Value(next.dbValue),
        pooledAt: Value(at),
        decidedAt: const Value(null),
        revisitAt: const Value(null),
      ),
    );
    await _log(ideaId, 'idea.reopened', {'reason': trimmed}, at);
    return _toIdea(row);
  });

  // --- Yardımcılar -----------------------------------------------------------

  /// K3: bu araştırma turunda (research_started_at sonrası) kabul edilmiş bir
  /// araştırma dosyası var mı. Önceki turun kabulü sayılmaz.
  Future<bool> _hasAcceptedBrief(IdeaRow idea) async {
    final since = idea.researchStartedAt;
    if (since == null) return false;
    final row =
        await (_db.select(_db.suggestions)
              ..where(
                (s) =>
                    s.ownerId.equals(_userId) &
                    s.ideaId.equals(idea.id) &
                    s.kind.equals(researchBriefKind) &
                    s.status.equals(BriefStatus.accepted.dbValue) &
                    s.createdAt.isBiggerOrEqualValue(
                      const UtcMillisConverter().toSql(since),
                    ),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  /// Fikrin o anki kanıt özeti (`idea_evidence`, yalnız bu sahibin kayıtları).
  Future<EvidenceSummary> _evidenceSummary(String ideaId) async {
    final rows = await (_db.select(
      _db.ideaEvidence,
    )..where((e) => e.ownerId.equals(_userId) & e.ideaId.equals(ideaId))).get();
    return summarize(
      rows.map(
        (r) => Evidence(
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
        ),
      ),
    );
  }

  /// expectedStatus farklıysa geçiş geçerli olsa bile bayat sayılır.
  IdeaStatus _transitionOrThrow(
    IdeaRow idea,
    IdeaAction action,
    IdeaStatus? expectedStatus,
  ) {
    final status = IdeaStatus.fromDb(idea.status);
    if (expectedStatus != null && status != expectedStatus) {
      throw InvalidTransitionError(idea.id, status, action);
    }
    final next = nextIdeaStatus(status, action);
    if (next == null) throw InvalidTransitionError(idea.id, status, action);
    return next;
  }

  /// Okunan durumu WHERE içinde yeniden denetler; satır değişmişse StaleStateError.
  Future<IdeaRow> _guardedUpdate(IdeaRow read, IdeasCompanion changes) async {
    final rows =
        await (_db.update(_db.ideas)..where(
              (i) =>
                  i.id.equals(read.id) &
                  i.ownerId.equals(_userId) &
                  i.status.equals(read.status),
            ))
            .writeReturning(changes);
    if (rows.isEmpty) throw StaleStateError(read.id);
    return rows.single;
  }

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

  Future<void> _logOverrides(
    String ideaId,
    List<Violation> overridden,
    String? reason,
    DateTime at,
  ) async {
    for (final v in overridden) {
      await _log(ideaId, 'limit.overridden', {
        'rule': v.rule,
        'reason': reason?.trim(),
      }, at);
    }
  }

  static IdeaFact _fact(IdeaRow r) => IdeaFact(
    id: r.id,
    status: IdeaStatus.fromDb(r.status),
    pooledAt: r.pooledAt,
  );

  static IdeaLists _partition(List<IdeaRow> rows) {
    final ideas = rows.map(_toIdea).toList();
    final researching = ideas
        .where((i) => i.status == IdeaStatus.researching)
        .toList();
    final pool = ideas.where((i) => i.status == IdeaStatus.pool).toList();
    final decided = ideas.where((i) => i.status.isDecided).toList();
    // CHECK kısıtları gereği araştırmadakilerde research_started_at, kararlılarda decided_at doludur.
    mergeSort(
      researching,
      compare: (a, b) => a.researchStartedAt!.compareTo(b.researchStartedAt!),
    );
    mergeSort(
      pool,
      compare: (a, b) {
        final byImportance = b.importance.value.compareTo(a.importance.value);
        return byImportance != 0
            ? byImportance
            : a.pooledAt.compareTo(b.pooledAt);
      },
    );
    mergeSort(decided, compare: (a, b) => b.decidedAt!.compareTo(a.decidedAt!));
    return IdeaLists(researching, pool, decided);
  }

  static Idea _toIdea(IdeaRow r) => Idea(
    id: r.id,
    title: r.title,
    pitch: r.pitch,
    importance: Importance.fromValue(r.importance),
    status: IdeaStatus.fromDb(r.status),
    revisitAt: r.revisitAt,
    createdAt: r.createdAt,
    pooledAt: r.pooledAt,
    researchStartedAt: r.researchStartedAt,
    decidedAt: r.decidedAt,
  );

  static IdeaEvent _toEvent(EventRow r) => IdeaEvent(
    id: r.id,
    type: r.type,
    actor: r.actor,
    payload: (jsonDecode(r.payload) as Map).cast<String, Object?>(),
    createdAt: r.createdAt,
  );

  static IdeaDecision _toDecision(DecisionRow r) {
    final alternatives = jsonDecode(r.alternatives) as List;
    final first = alternatives.isEmpty ? null : alternatives.first;
    return IdeaDecision(
      verdict: Verdict.values.firstWhere((v) => v.dbValue == r.choice),
      rationale: r.rationale,
      rejectedAlternative: first is Map ? first['name'] as String? : null,
      decidedAt: r.decidedAt,
    );
  }
}
