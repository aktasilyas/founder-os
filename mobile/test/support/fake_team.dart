import 'dart:async';

import 'package:founder_os/domain/team/bridge_settings.dart';
import 'package:founder_os/domain/team/digest.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_gateway.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Bellek içi ayar deposu; çağrıları sayılır.
class MemorySettingsStore implements BridgeSettingsStore {
  MemorySettingsStore({this.address, this.token});

  String? address;
  String? token;
  int saveAddressCalls = 0;

  @override
  Future<BridgeSettings?> read() async {
    final a = address;
    final t = token;
    return a == null || t == null ? null : BridgeSettings(baseUrl: a, token: t);
  }

  @override
  Future<String?> readAddress() async => address;

  @override
  Future<void> saveAddress(String baseUrl) async {
    saveAddressCalls++;
    address = baseUrl;
  }

  @override
  Future<void> saveToken(String value) async => token = value;

  @override
  Future<void> clearToken() async => token = null;
}

/// Ekran testleri için programlanabilir kapı.
class FakeTeamGateway implements TeamGateway {
  bool healthy = true;
  TeamFailure? healthFailure;
  TeamFailure? listFailure;
  TeamFailure? pairFailure;
  String pairToken = 'gizli-belirtec-123';
  final List<(String, String)> pairCalls = [];
  int listCalls = 0;
  List<TeamProjectSummary> projects = const [];

  /// `createProject` çağrıları: (id, ad, fikir, gerekçe).
  final List<(String, String, String, String?)> createCalls = [];

  /// `createProject` çağrılarının `sourceIdeaId` değerleri, aynı sırayla.
  final List<String?> createSourceIds = [];

  /// Sıradaki `createProject` çağrıları bunlarla sırayla başarısız olur.
  final List<TeamFailure> createFailures = [];

  /// `/api/health` yanıtındaki `activeProjectLimit`; null eski köprüdür.
  int? activeLimit = 2;
  int limitCalls = 0;

  @override
  Future<int?> activeProjectLimit() async {
    limitCalls++;
    return activeLimit;
  }

  /// Doluysa `createProject` bu tamamlanana dek bekler.
  Completer<void>? createGate;

  @override
  Future<bool> health() async {
    if (healthFailure case final f?) throw TeamException(f);
    return healthy;
  }

  @override
  Future<String> pair(String baseUrl, String code) async {
    pairCalls.add((baseUrl, code));
    if (pairFailure case final f?) throw TeamException(f);
    return pairToken;
  }

  @override
  Future<List<TeamProjectSummary>> listProjects() async {
    listCalls++;
    if (listFailure case final f?) throw TeamException(f);
    return projects;
  }

  /// `listArchivedProjects` yanıtı ve hatası (ARSIV-1).
  List<TeamProjectSummary> archivedProjects = const [];
  TeamFailure? archivedFailure;
  int archivedCalls = 0;

  @override
  Future<List<TeamProjectSummary>> listArchivedProjects() async {
    archivedCalls++;
    if (archivedFailure case final f?) throw TeamException(f);
    return archivedProjects;
  }

  /// `getProject` yanıtları; yoksa `Rejected('Proje bulunamadı.')`.
  final Map<String, TeamProject> details = {};

  /// Doluysa `getProject` bununla başarısız olur.
  TeamFailure? getFailure;
  final List<String> getCalls = [];

  /// Doluysa `getProject` bu tamamlanana dek bekler (meşguliyet testi).
  Completer<void>? getGate;

  @override
  Future<TeamProject> getProject(String id) async {
    getCalls.add(id);
    if (getGate case final gate?) await gate.future;
    if (getFailure case final f?) throw TeamException(f);
    final p = details[id];
    if (p == null) throw const TeamException(Rejected('Proje bulunamadı.'));
    return p;
  }

  @override
  Future<TeamProject> createProject({
    required String id,
    required String name,
    required String idea,
    String? overrideReason,
    String? sourceIdeaId,
  }) async {
    createCalls.add((id, name, idea, overrideReason));
    createSourceIds.add(sourceIdeaId);
    if (createGate case final gate?) await gate.future;
    if (createFailures.isNotEmpty) {
      throw TeamException(createFailures.removeAt(0));
    }
    return TeamProject(
      id: id,
      name: name,
      idea: idea,
      createdAt: DateTime.utc(2026, 11, 25),
      phase: TeamPhase.working,
      stage: TeamStage.research,
    );
  }

  /// (jobId, approve, note)
  final List<(String, bool, String?)> decideCalls = [];
  final List<String> retryCalls = [];
  final List<String> cancelCalls = [];
  final List<String> archiveCalls = [];

  /// Sıradaki eylem çağrıları bunlarla sırayla başarısız olur.
  final List<TeamFailure> actionFailures = [];

  /// Doluysa eylem yanıtı bu tamamlanana dek bekler (çift dokunma testi).
  Completer<void>? actionGate;

  /// Doluysa eylemler bunu (TeamException olmayan hata) fırlatır.
  Object? actionError;

  Future<void> _action() async {
    final gate = actionGate;
    if (gate != null) await gate.future;
    if (actionError case final e?) throw e;
    if (actionFailures.isNotEmpty) {
      throw TeamException(actionFailures.removeAt(0));
    }
  }

  @override
  Future<void> decide(String jobId, {required bool approve, String? note}) {
    decideCalls.add((jobId, approve, note));
    return _action();
  }

  /// `dropFeature` çağrıları: (projectId, seq).
  final List<(String, int)> dropCalls = [];

  /// Doluysa `dropFeature` bununla başarısız olur (tek seferlik değil).
  TeamException? dropFailure;

  @override
  Future<void> dropFeature(String projectId, int seq) {
    dropCalls.add((projectId, seq));
    if (dropFailure case final e?) return Future.error(e);
    return _action();
  }

  /// `addRequest` çağrıları: (projectId, metin, refSeq, gerekçe).
  final List<(String, String, int?, String?)> addRequestCalls = [];

  /// `addRequest` yanıtı; null ise çağrıdan bir madde üretilir.
  TeamFeature? addRequestResult;

  /// `201` geldi ama gövde çözülemedi: geçit null döner.
  bool addRequestUndecodable = false;

  @override
  Future<TeamFeature?> addRequest(
    String projectId,
    String text, {
    int? refSeq,
    String? overrideReason,
  }) async {
    addRequestCalls.add((projectId, text, refSeq, overrideReason));
    await _action();
    if (addRequestUndecodable) return null;
    return addRequestResult ??
        TeamFeature(
          seq: 1,
          kind: TeamFeatureKind.request,
          title: text,
          state: TeamFeatureState.pending,
          refSeq: refSeq,
        );
  }

  /// `revise` çağrıları: (jobId, not).
  final List<(String, String)> reviseCalls = [];

  @override
  Future<void> revise(String jobId, {required String note}) {
    reviseCalls.add((jobId, note));
    return _action();
  }

  /// `retry` notları, çağrı sırasıyla (notsuz çağrıda null).
  final List<String?> retryNotes = [];

  /// `retry` yanıtı; null ise köprü gövdesini çözülemez sayar.
  TeamJob? retryResult;

  @override
  Future<TeamJob?> retry(String jobId, {String? note}) async {
    retryCalls.add(jobId);
    retryNotes.add(note);
    await _action();
    return retryResult;
  }

  @override
  Future<void> cancel(String jobId) {
    cancelCalls.add(jobId);
    return _action();
  }

  @override
  Future<void> archiveProject(String id) {
    archiveCalls.add(id);
    return _action();
  }

  /// Köprüdeki hedefler; null eski köprüdür (`404`, bölüm gizli). Varsayılan
  /// null: hedeften habersiz eski testler ve görüntüler değişmez.
  List<Goal>? goals;
  int goalListCalls = 0;

  /// Doluysa `listGoals` bununla başarısız olur.
  TeamFailure? goalListFailure;

  /// `addGoal` çağrıları: (başlık, ufuk).
  final List<(String, GoalHorizon)> addGoalCalls = [];
  final List<String> archiveGoalCalls = [];

  /// Sıradaki hedef eylemleri bunlarla sırayla başarısız olur.
  final List<TeamFailure> goalFailures = [];

  /// Doluysa hedef eylemleri bu tamamlanana dek bekler.
  Completer<void>? goalGate;

  @override
  Future<List<Goal>?> listGoals() async {
    goalListCalls++;
    if (goalListFailure case final f?) throw TeamException(f);
    return goals;
  }

  Future<void> _goalAction() async {
    if (goalGate case final gate?) await gate.future;
    if (goalFailures.isNotEmpty) throw TeamException(goalFailures.removeAt(0));
  }

  @override
  Future<Goal> addGoal({
    required String title,
    required GoalHorizon horizon,
  }) async {
    addGoalCalls.add((title, horizon));
    await _goalAction();
    final goal = Goal(
      id: 'g-${addGoalCalls.length}',
      title: title,
      horizon: horizon,
      createdAt: DateTime.utc(2026, 11, 30, 9, addGoalCalls.length),
    );
    goals = [...?goals, goal];
    return goal;
  }

  @override
  Future<void> archiveGoal(String id) async {
    archiveGoalCalls.add(id);
    await _goalAction();
    goals = [
      for (final g in goals ?? const <Goal>[])
        if (g.id != id) g,
    ];
  }

  /// Köprünün özeti; null eski köprüdür (`404`, kart gizli). Varsayılan
  /// null: özetten habersiz eski testler ve görüntüler değişmez.
  Digest? digest;
  int digestCalls = 0;

  /// Doluysa `getDigest` bununla başarısız olur.
  TeamFailure? digestFailure;

  @override
  Future<Digest?> getDigest() async {
    digestCalls++;
    if (digestFailure case final f?) throw TeamException(f);
    return digest;
  }

  /// Akış açılınca önce bunlar verilir.
  final List<TeamEvent> history = [];
  final List<(String, int)> streamCalls = [];
  StreamController<TeamEvent>? _events;

  /// Açık akış var mı (abonelik iptal edilince false).
  bool get streamOpen => _events?.hasListener ?? false;

  /// Şu an dinlenen akış sayısı ve şimdiye dek görülen en büyüğü.
  int openStreams = 0;
  int maxOpenStreams = 0;

  void Function()? _onConnected;

  void emit(TeamEvent event) => _events?.add(event);

  /// Akışın (yeniden) bağlandığını bildirir; olay vermez.
  void connect() => _onConnected?.call();

  void emitError(TeamFailure failure) =>
      _events?.addError(TeamException(failure));

  Future<void> closeStream() async => _events?.close();

  @override
  Stream<TeamEvent> projectEvents(
    String projectId, {
    int afterGlobalId = 0,
    void Function()? onConnected,
  }) {
    streamCalls.add((projectId, afterGlobalId));
    _onConnected = onConnected;
    late final StreamController<TeamEvent> c;
    c = StreamController<TeamEvent>(
      onListen: () {
        openStreams++;
        if (openStreams > maxOpenStreams) maxOpenStreams = openStreams;
        for (final e in history) {
          if (e.globalId > afterGlobalId) c.add(e);
        }
      },
      onCancel: () => openStreams--,
    );
    _events = c;
    return c.stream;
  }
}
