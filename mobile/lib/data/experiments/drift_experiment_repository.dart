// Hipotez ve deney deposu (BETA-B1). Kayıt ve olay aynı işlemde yazılır;
// değişmezlik ve sahiplik zinciri ayrıca veritabanı tetikleyicilerindedir.
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:founder_os/data/db/app_database.dart';
import 'package:founder_os/domain/common/clock.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

const _actor = 'user';

final class DriftExperimentRepository implements ExperimentRepository {
  DriftExperimentRepository(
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
  Stream<List<Hypothesis>> watchHypotheses(String ideaId) => _db
      .customSelect(
        'SELECT * FROM hypotheses WHERE owner_id = ?1 AND idea_id = ?2 '
        'ORDER BY created_at, rowid',
        variables: [Variable.withString(_userId), Variable.withString(ideaId)],
        readsFrom: {_db.hypotheses},
      )
      .map((row) => _toHypothesis(_db.hypotheses.map(row.data)))
      .watch();

  @override
  Stream<List<Experiment>> watchExperiments(String hypothesisId) => _db
      .customSelect(
        'SELECT * FROM experiments WHERE owner_id = ?1 AND hypothesis_id = ?2 '
        'ORDER BY created_at, rowid',
        variables: [
          Variable.withString(_userId),
          Variable.withString(hypothesisId),
        ],
        readsFrom: {_db.experiments},
      )
      .map((row) => _toExperiment(_db.experiments.map(row.data)))
      .watch();

  // --- Yazma -----------------------------------------------------------------

  @override
  Future<Hypothesis> addHypothesis({
    required String ideaId,
    required HypothesisKind kind,
    required String statement,
  }) async {
    final draft = HypothesisDraft(kind: kind, statement: statement).validated();
    return _db.transaction(() async {
      await _requireGoIdea(ideaId, notFoundId: ideaId);
      final at = _clock.now();
      final row = await _db
          .into(_db.hypotheses)
          .insertReturning(
            HypothesesCompanion.insert(
              id: _newId(),
              ownerId: _userId,
              ideaId: ideaId,
              kind: draft.kind.json,
              statement: draft.statement,
              createdAt: at,
            ),
          );
      await _log(ideaId, 'hypothesis.added', {
        'hypothesisId': row.id,
        'kind': row.kind,
      }, at);
      return _toHypothesis(row);
    });
  }

  @override
  Future<Experiment> addExperiment({
    required String hypothesisId,
    required String method,
    required String metric,
    required String unit,
    required Direction direction,
    required double successValue,
    required double stopValue,
    required DateTime deadline,
  }) async {
    final at = _clock.now();
    final draft = ExperimentDraft(
      method: method,
      metric: metric,
      unit: unit,
      direction: direction,
      successValue: successValue,
      stopValue: stopValue,
      deadline: deadline,
    ).validated(at);
    return _db.transaction(() async {
      final hypothesis = await _requireHypothesis(hypothesisId);
      await _requireGoIdea(hypothesis.ideaId, notFoundId: hypothesisId);
      final row = await _db
          .into(_db.experiments)
          .insertReturning(
            ExperimentsCompanion.insert(
              id: _newId(),
              ownerId: _userId,
              hypothesisId: hypothesisId,
              method: draft.method,
              metric: draft.metric,
              unit: draft.unit,
              direction: draft.direction.json,
              successValue: draft.successValue,
              stopValue: draft.stopValue,
              deadline: draft.deadline,
              createdAt: at,
            ),
          );
      await _log(hypothesis.ideaId, 'experiment.added', {
        'experimentId': row.id,
        'hypothesisId': hypothesisId,
      }, at);
      return _toExperiment(row);
    });
  }

  @override
  Future<Experiment> recordResult({
    required String experimentId,
    required double value,
    required ResultSource source,
    String? ref,
  }) async {
    // Alan kuralları kayda bakmadan; kayıt anı kuralı işlem içinde.
    final at = _clock.now();
    final draft = ResultDraft(
      value: value,
      source: source,
      ref: ref,
    ).validated(experimentCreatedAt: at, recordedAt: at);
    return _db.transaction(() async {
      final existing =
          await (_db.select(_db.experiments)..where(
                (e) => e.id.equals(experimentId) & e.ownerId.equals(_userId),
              ))
              .getSingleOrNull();
      if (existing == null) throw NotFoundError(experimentId);
      if (existing.resultRecordedAt != null) {
        throw ExperimentStateError(experimentId);
      }
      final hypothesis = await _requireHypothesis(existing.hypothesisId);
      await _requireGoIdea(hypothesis.ideaId, notFoundId: experimentId);
      draft.validated(experimentCreatedAt: existing.createdAt, recordedAt: at);
      final updated =
          await (_db.update(_db.experiments)..where(
                (e) =>
                    e.id.equals(experimentId) &
                    e.ownerId.equals(_userId) &
                    e.resultRecordedAt.isNull(),
              ))
              .writeReturning(
                ExperimentsCompanion(
                  resultValue: Value(draft.value),
                  resultSource: Value(draft.source.json),
                  resultRef: Value(draft.ref),
                  resultRecordedAt: Value(at),
                ),
              );
      if (updated.length != 1) throw ExperimentStateError(experimentId);
      await _log(hypothesis.ideaId, 'experiment.result_recorded', {
        'experimentId': experimentId,
        'source': draft.source.json,
      }, at);
      return _toExperiment(updated.single);
    });
  }

  // --- Yardımcılar -----------------------------------------------------------

  /// Fikir aynı sahibin ve `go` olmalı. Fikir yoksa `NotFoundError`
  /// ([notFoundId] ile: çağıranın aradığı kimlik).
  Future<void> _requireGoIdea(
    String ideaId, {
    required String notFoundId,
  }) async {
    final idea =
        await (_db.select(_db.ideas)
              ..where((i) => i.id.equals(ideaId) & i.ownerId.equals(_userId)))
            .getSingleOrNull();
    if (idea == null) throw NotFoundError(notFoundId);
    final status = IdeaStatus.fromDb(idea.status);
    if (status != IdeaStatus.go) throw HypothesisStateError(ideaId, status);
  }

  Future<HypothesisRow> _requireHypothesis(String hypothesisId) async {
    final row =
        await (_db.select(_db.hypotheses)..where(
              (h) => h.id.equals(hypothesisId) & h.ownerId.equals(_userId),
            ))
            .getSingleOrNull();
    if (row == null) throw NotFoundError(hypothesisId);
    return row;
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

  Hypothesis _toHypothesis(HypothesisRow r) => Hypothesis(
    id: r.id,
    ideaId: r.ideaId,
    kind: HypothesisKind.fromJson(r.kind),
    statement: r.statement,
    createdAt: r.createdAt,
  );

  Experiment _toExperiment(ExperimentRow r) => Experiment(
    id: r.id,
    hypothesisId: r.hypothesisId,
    method: r.method,
    metric: r.metric,
    unit: r.unit,
    direction: Direction.fromJson(r.direction),
    successValue: r.successValue,
    stopValue: r.stopValue,
    deadline: r.deadline,
    createdAt: r.createdAt,
    resultValue: r.resultValue,
    resultSource: r.resultSource == null
        ? null
        : ResultSource.fromJson(r.resultSource!),
    resultRef: r.resultRef,
    resultRecordedAt: r.resultRecordedAt,
  );
}
