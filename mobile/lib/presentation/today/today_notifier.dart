import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/digest.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/domain/team/office_state.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_gateway.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/presentation/team/team_providers.dart';

/// Bugün ekranı görünürken listenin yeniden okunma aralığı (D1).
const todayRefreshInterval = Duration(seconds: 15);

@immutable
class TodayState {
  const TodayState({
    this.projects,
    this.failure,
    this.focusId,
    this.details = const {},
    this.events = const [],
    this.goals = const GoalsState(),
    this.digest = const DigestState(),
  });

  /// Köprüdeki projeler (`sortForList` sırasıyla); ilk okuma bitmeden null.
  final List<TeamProjectSummary>? projects;

  /// Son okumanın hatası; varsa ekran ofis kartının yerinde iletiyi gösterir.
  final TeamFailure? failure;

  /// Odak proje (`focusProjectId`); yoksa null.
  final String? focusId;

  /// Odak proje ile çalışan, karar bekleyen ve düşen projelerin ayrıntısı.
  /// Okunamayan proje yoktur; kalemi özetten çıkar.
  final Map<String, TeamProject> details;

  /// Odak projenin olayları, `globalId` sırasıyla, yinelemesiz.
  final List<TeamEvent> events;

  /// Hedefler bölümünün durumu; projelerden bağımsız okunur.
  final GoalsState goals;

  /// "Son 24 saat" kartının durumu; projelerden bağımsız okunur.
  final DigestState digest;

  bool get loaded => projects != null;

  /// Arşivlenmemiş projeler (odak seçimiyle aynı kural); liste yoksa null.
  List<TeamProjectSummary>? get liveProjects =>
      projects?.where((p) => p.archivedAt == null).toList();

  TeamProject? get focus => focusId == null ? null : details[focusId];

  OfficeState get office => officeState(focus, events);
}

/// Bugün ekranındaki hedefler. Okuma düşerse projeler etkilenmez.
@immutable
class GoalsState {
  const GoalsState({this.goals, this.unsupported = false, this.failure});

  /// Etkin hedefler; ilk okuma bitmeden, köprü desteklemiyorsa ya da okuma
  /// hiç başarmadıysa null.
  final List<Goal>? goals;

  /// Köprü `/api/goals` ucunu tanımıyor (`404`, eski köprü): bölüm gizlenir.
  final bool unsupported;

  /// Son okumanın hatası (açık yenilemede ya da hiç okunamadıysa).
  final TeamFailure? failure;

  /// Bölüm gösterilir mi: köprü destekliyor ve en az bir sonuç (liste ya da
  /// hata) var.
  bool get visible => !unsupported && (goals != null || failure != null);
}

/// Bugün ekranındaki "Son 24 saat" özeti (F1-4). Okuma düşerse projeler ve
/// hedefler etkilenmez.
@immutable
class DigestState {
  const DigestState({this.digest, this.unsupported = false, this.failure});

  /// Köprünün özeti; ilk okuma bitmeden, köprü desteklemiyorsa ya da okuma
  /// hiç başarmadıysa null.
  final Digest? digest;

  /// Köprü `/api/digest` ucunu tanımıyor (`404`, eski köprü): kart gizlenir.
  final bool unsupported;

  /// Son okumanın hatası (açık yenilemede ya da hiç okunamadıysa).
  final TeamFailure? failure;

  /// Kart gösterilir mi: köprü destekliyor ve elde bir özet var. Hata iletisi
  /// gösterilmez; özet yoksa kart görünmez.
  bool get visible => !unsupported && digest != null;
}

/// D1'in durumu: proje listesini okur, odak projeyi seçer, onun ayrıntısını
/// ve akışını dinler. Yalnız ekran görünürken çalışır: liste 15 saniyede bir
/// yeniden okunur, akış açık kalır; gizlenince ikisi de durur. Odak değişince
/// eski akış kapanır (açık akış en çok bir tanedir).
class TodayNotifier extends Notifier<TodayState> {
  StreamSubscription<TeamEvent>? _subscription;
  String? _subscribedId;
  Timer? _timer;
  bool _visible = false;
  Future<void>? _inflight;
  bool _loadAgain = false;
  bool _explicitPending = false;

  TeamGateway get _gateway => ref.read(teamGatewayProvider);

  bool get _terminal => switch (state.failure) {
    Unauthorized() || NotConfigured() => true,
    _ => false,
  };

  @override
  TodayState build() {
    ref.onDispose(() {
      _timer?.cancel();
      unawaited(_subscription?.cancel());
    });
    return const TodayState();
  }

  /// Ekran görünür oldu ya da gizlendi.
  void setVisible(bool visible) {
    if (!ref.mounted || visible == _visible) return;
    _visible = visible;
    if (visible) {
      _timer = Timer.periodic(todayRefreshInterval, (_) {
        // 401 ve ayarsız köprü kendiliğinden düzelmez: yoklama istek atmaz;
        // sekmeye dönüş, aşağı çekme ya da düğme yeniden dener.
        if (!_terminal) unawaited(refresh(background: true));
      });
      unawaited(refresh());
    } else {
      _timer?.cancel();
      _timer = null;
      _closeSubscription();
    }
  }

  /// Listeyi ve ayrıntıları yeniden okur. Uçuştaki okuma varsa bitince bir
  /// kez daha okur. [background] arka plan yoklamasıdır: liste zaten
  /// yüklüyse geçici bir hata ofisi bozmaz, önceki durum ve akış kalır; hata
  /// yalnız ilk okumada ve açık yenilemede (aşağı çekme, "Yeniden dene")
  /// gösterilir. 401 ve ayarsız köprü her durumda gösterilir.
  Future<void> refresh({bool background = false}) {
    if (!background) _explicitPending = true;
    final current = _inflight;
    if (current != null) {
      _loadAgain = true;
      return current;
    }
    final run = _inflight = _load().whenComplete(() => _inflight = null);
    return run;
  }

  Future<void> _load() async {
    do {
      _loadAgain = false;
      final explicit = _explicitPending;
      _explicitPending = false;
      await _loadOnce(background: !explicit);
    } while (_loadAgain && ref.mounted);
  }

  Future<void> _loadOnce({required bool background}) async {
    // Hedefler projelerle birlikte okunur; hatası yakalanır, projeleri düşürmez.
    final goalsRead = _readGoals(background: background);
    final digestRead = _readDigest(background: background);
    try {
      final projects = sortForList(await _gateway.listProjects());
      final focusId = focusProjectId(projects);
      final ids = {
        ?focusId,
        for (final p in projects)
          if (p.archivedAt == null &&
              (p.phase == TeamPhase.working ||
                  p.phase == TeamPhase.awaitingDecision ||
                  p.phase == TeamPhase.failed))
            p.id,
      };
      final details = <String, TeamProject>{};
      for (final id in ids) {
        final detail = await _detail(id);
        if (detail != null) details[id] = detail;
      }
      if (!ref.mounted) return;
      if (focusId != null && !details.containsKey(focusId)) {
        // Odak projenin ayrıntısı okunamadı: eski ayrıntı yoksa hata.
        throw const TeamException(Unreachable());
      }
      final goals = await goalsRead;
      final digest = await digestRead;
      if (!ref.mounted) return;
      final sameFocus = focusId == state.focusId;
      state = TodayState(
        projects: projects,
        focusId: focusId,
        details: details,
        events: sameFocus ? state.events : const [],
        goals: goals,
        digest: digest,
      );
      _syncSubscription();
    } on TeamException catch (e) {
      if (!ref.mounted) return;
      _fail(e.failure, background: background);
    } on Object catch (e) {
      if (!ref.mounted) return;
      if (kDebugMode) debugPrint('today load: $e');
      _fail(const Unexpected('today'), background: background);
    }
  }

  /// Hedefleri okur; hiçbir zaman atmaz. `null` yanıt desteklenmiyor
  /// demektir. Arka plan okumasında geçici hata yüklü listeyi korur.
  Future<GoalsState> _readGoals({required bool background}) async {
    try {
      final goals = await _gateway.listGoals();
      return goals == null
          ? const GoalsState(unsupported: true)
          : GoalsState(goals: goals);
    } on TeamException catch (e) {
      final previous = state.goals;
      if (background && previous.goals != null) return previous;
      return GoalsState(goals: previous.goals, failure: e.failure);
    } on Object catch (e) {
      if (kDebugMode) debugPrint('today goals: $e');
      final previous = state.goals;
      if (background && previous.goals != null) return previous;
      return GoalsState(
        goals: previous.goals,
        failure: const Unexpected('goals'),
      );
    }
  }

  /// Özeti okur; hiçbir zaman atmaz. `null` yanıt desteklenmiyor demektir.
  /// Arka plan okumasında geçici hata yüklü özeti korur.
  Future<DigestState> _readDigest({required bool background}) async {
    TeamFailure failure;
    try {
      final digest = await _gateway.getDigest();
      return digest == null
          ? const DigestState(unsupported: true)
          : DigestState(digest: digest);
    } on TeamException catch (e) {
      failure = e.failure;
    } on Object catch (e) {
      if (kDebugMode) debugPrint('today digest: $e');
      failure = const Unexpected('digest');
    }
    final previous = state.digest;
    if (background && previous.digest != null) return previous;
    return DigestState(failure: failure);
  }

  /// Hedef ekler; başarıda listeyi yeniden okur ve null döner. Hatada
  /// gösterilecek başarısızlığı döner (409 ve 400'de köprünün iletisi).
  /// Yalnız kullanıcı dokunuşundan çağrılır; yinelenmez.
  Future<TeamFailure?> addGoal(String title, GoalHorizon horizon) =>
      _goalAction(() => _gateway.addGoal(title: title, horizon: horizon));

  /// Hedefi arşivler ("Tamamlandı"); başarıda listeyi yeniden okur.
  Future<TeamFailure?> archiveGoal(String id) =>
      _goalAction(() => _gateway.archiveGoal(id));

  Future<TeamFailure?> _goalAction(Future<Object?> Function() action) async {
    try {
      await action();
    } on TeamException catch (e) {
      return e.failure;
    } on Object catch (e) {
      if (kDebugMode) debugPrint('today goal action: $e');
      return const Unexpected('goals');
    }
    if (ref.mounted) await refresh(background: true);
    return null;
  }

  /// Ayrıntıyı okur; kalıcı olmayan hatada önceki ayrıntı kalır.
  Future<TeamProject?> _detail(String id) async {
    try {
      return await _gateway.getProject(id);
    } on TeamException catch (e) {
      switch (e.failure) {
        case Unauthorized() || NotConfigured():
          rethrow;
        default:
          return state.details[id];
      }
    }
  }

  void _fail(TeamFailure failure, {bool background = false}) {
    final terminal = switch (failure) {
      Unauthorized() || NotConfigured() => true,
      _ => false,
    };
    // Arka plan yoklaması geçici hatada yüklü ofisi ve akışı korur.
    if (background && !terminal && state.loaded) return;
    state = TodayState(
      projects: state.projects,
      failure: failure,
      focusId: state.focusId,
      details: state.details,
      events: state.events,
      goals: state.goals,
      digest: state.digest,
    );
    _closeSubscription();
  }

  /// Görünürken odak projenin akışını açık tutar; odak değişince eskisini
  /// kapatır.
  void _syncSubscription() {
    final id = state.focusId;
    if (!_visible || _terminal || state.failure != null || id == null) {
      _closeSubscription();
      return;
    }
    if (_subscribedId == id) return;
    _closeSubscription();
    _subscribedId = id;
    final after = state.events.isEmpty ? 0 : state.events.last.globalId;
    _subscription = _gateway
        .projectEvents(id, afterGlobalId: after)
        .listen(
          (e) => _onEvent(id, e),
          onError: (Object error) => _onStreamError(id, error),
          cancelOnError: false,
        );
  }

  void _closeSubscription() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _subscribedId = null;
  }

  void _onEvent(String projectId, TeamEvent event) {
    if (!ref.mounted || projectId != _subscribedId) return;
    final events = state.events;
    if (events.any((e) => e.globalId == event.globalId)) return;
    final next = [...events, event];
    if (events.isNotEmpty && event.globalId < events.last.globalId) {
      next.sort((a, b) => a.globalId.compareTo(b.globalId));
    }
    final stageChanged = events.isNotEmpty && events.last.stage != event.stage;
    state = TodayState(
      projects: state.projects,
      failure: state.failure,
      focusId: state.focusId,
      details: state.details,
      events: next,
      goals: state.goals,
      digest: state.digest,
    );
    // Köprünün durum olayı bir iş geçişidir (kuyruk→koşu, koşu→bitti,
    // koşu→iptal; son maddenin otomatik birleştirmesi dahil); aşama
    // değişmeyebilir ve ardından olay gelmeyebilir. Aşamadan bağımsız
    // yeniden okutur (`ProjectDetailNotifier` ile aynı koşul).
    final jobMoved =
        event.type == TeamEventType.status && event.agent == bridgeAgent;
    if (stageChanged ||
        jobMoved ||
        event.type == TeamEventType.gate ||
        event.type == TeamEventType.result ||
        event.type == TeamEventType.error) {
      unawaited(refresh(background: true));
    }
  }

  void _onStreamError(String projectId, Object error) {
    if (!ref.mounted || projectId != _subscribedId) return;
    final failure = error is TeamException ? error.failure : null;
    switch (failure) {
      case Unauthorized() || NotConfigured():
        _fail(failure!);
      case Rejected():
        // Proje köprüde yok: akış kapandı, liste yeniden okunur.
        _closeSubscription();
        unawaited(refresh(background: true));
      default:
        // Kapı kendisi yeniden bağlanır.
        break;
    }
  }
}

/// D1 durumu; ekran kapanınca akış ve zamanlayıcı kapanır.
final todayProvider = NotifierProvider.autoDispose<TodayNotifier, TodayState>(
  TodayNotifier.new,
);
