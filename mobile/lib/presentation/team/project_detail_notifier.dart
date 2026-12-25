import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/activity_text.dart' show bridgeAgent;
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_gateway.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/presentation/team/team_providers.dart';

/// Canlı akışın bağlantı durumu; `reconnecting` iken ekranda şerit görünür.
enum FeedConnection { live, reconnecting }

/// Kullanıcı dokunuşuyla giden eylemler.
enum DetailAction {
  approve,
  reject,
  revise,
  retry,
  cancel,
  archive,
  drop,
  request,
}

/// Bir eylemin sonucu.
sealed class ActionOutcome {
  const ActionOutcome();
}

/// İstek kabul edildi. [value] ağ geçidinin döndüğü değerdir (ör. `retry`'ın
/// açtığı yeni iş); yoksa null.
final class ActionDone extends ActionOutcome {
  const ActionDone([this.value]);

  final Object? value;
}

/// Gönderilmedi (başka eylem sürüyor) ya da köprü durumu çoktan değişmişti
/// (karar `409`); ekran hata göstermez, durum yeniden okunur.
final class ActionIgnored extends ActionOutcome {
  const ActionIgnored();
}

/// İstek başarısız; ekran [failure]'ı bildirir.
final class ActionFailed extends ActionOutcome {
  const ActionFailed(this.failure);

  final TeamFailure failure;
}

const _keep = Object();

/// Reddedilen son yeniden denemenin işi ve köprünün metni.
typedef RetryRejection = ({String jobId, String message});

@immutable
class ProjectDetailState {
  const ProjectDetailState({
    this.project,
    this.failure,
    this.events = const [],
    this.connection = FeedConnection.live,
    this.busyAction,
    this.feedReady = false,
    this.retryRejection,
  });

  final TeamProject? project;

  /// Yükleme hatası. `Unauthorized` ve `NotConfigured` kalıcıdır: ekran
  /// yeniden eşleştirme kartını gösterir, başka istek atılmaz.
  final TeamFailure? failure;

  /// `globalId` sırasıyla, yinelemesiz.
  final List<TeamEvent> events;
  final FeedConnection connection;
  final DetailAction? busyAction;

  /// Akış en az bir kez bağlandı, olay verdi ya da hata bildirdi. Öncesinde
  /// ekran "Henüz olay yok" yerine bağlanma durumunu gösterir (A38).
  final bool feedReady;

  /// Son retry'ın köprü reddi (`Rejected`); takıldı kartında kalıcı görünür.
  /// Başarılı retry'da ya da yeniden okumada son iş değişince silinir.
  final RetryRejection? retryRejection;

  ProjectDetailState copyWith({
    Object? project = _keep,
    Object? failure = _keep,
    List<TeamEvent>? events,
    FeedConnection? connection,
    Object? busyAction = _keep,
    bool? feedReady,
    Object? retryRejection = _keep,
  }) => ProjectDetailState(
    project: project == _keep ? this.project : project as TeamProject?,
    failure: failure == _keep ? this.failure : failure as TeamFailure?,
    events: events ?? this.events,
    connection: connection ?? this.connection,
    busyAction: busyAction == _keep
        ? this.busyAction
        : busyAction as DetailAction?,
    feedReady: feedReady ?? this.feedReady,
    retryRejection: retryRejection == _keep
        ? this.retryRejection
        : retryRejection as RetryRejection?,
  );
}

/// P3'ün durumu: projeyi yükler, akışa abone olur; her `gate`, `result`,
/// `error` olayında ve aşama değişen ilk olayda projeyi yeniden okur. Karar,
/// yeniden deneme, iptal ve kaldırma yalnız ekrandaki dokunuştan çağrılır ve
/// asla kendiliğinden yinelenmez.
class ProjectDetailNotifier extends Notifier<ProjectDetailState> {
  ProjectDetailNotifier(this.projectId);

  final String projectId;

  StreamSubscription<TeamEvent>? _subscription;
  TeamStage? _lastStage;
  Future<void>? _inflight;
  bool _loadAgain = false;

  TeamGateway get _gateway => ref.read(teamGatewayProvider);

  bool get _terminal => switch (state.failure) {
    Unauthorized() || NotConfigured() => true,
    _ => false,
  };

  @override
  ProjectDetailState build() {
    ref.onDispose(() => _subscription?.cancel());
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      unawaited(reload());
      _subscribe();
    });
    return const ProjectDetailState();
  }

  void _subscribe() {
    _subscription = _gateway
        .projectEvents(projectId, onConnected: _onConnected)
        .listen(_onEvent, onError: _onStreamError, cancelOnError: false);
  }

  void _onConnected() {
    if (!ref.mounted) return;
    if (state.connection == FeedConnection.live && state.feedReady) return;
    state = state.copyWith(connection: FeedConnection.live, feedReady: true);
  }

  void _onEvent(TeamEvent event) {
    if (!ref.mounted) return;
    final events = state.events;
    final needsSort =
        events.isNotEmpty && event.globalId < events.last.globalId;
    if (events.any((e) => e.globalId == event.globalId)) {
      if (state.connection != FeedConnection.live || !state.feedReady) {
        state = state.copyWith(
          connection: FeedConnection.live,
          feedReady: true,
        );
      }
      return;
    }
    final next = [...events, event];
    if (needsSort) next.sort((a, b) => a.globalId.compareTo(b.globalId));
    state = state.copyWith(
      events: next,
      connection: FeedConnection.live,
      feedReady: true,
    );
    final stageChanged = _lastStage != null && event.stage != _lastStage;
    _lastStage = event.stage;
    // Köprü durum olayını yalnız iş durumu değişince yazar (kuyruk→koşu,
    // koşu→bitti, koşu→iptal; son maddenin otomatik birleştirmesi dahil);
    // aşama değişmeyebilir ve ardından olay gelmeyebilir. Her biri telefondaki
    // durumu eskitir, aşamadan bağımsız yeniden okutur.
    final jobMoved =
        event.type == TeamEventType.status && event.agent == bridgeAgent;
    if (stageChanged ||
        jobMoved ||
        event.type == TeamEventType.gate ||
        event.type == TeamEventType.result ||
        event.type == TeamEventType.error) {
      unawaited(reload());
    }
  }

  void _onStreamError(Object error) {
    if (!ref.mounted) return;
    final failure = error is TeamException ? error.failure : null;
    switch (failure) {
      case Unauthorized() || NotConfigured():
        _stop(failure!);
      case Rejected():
        // Proje köprüde yok: akış kapandı.
        state = state.copyWith(failure: state.project == null ? failure : null);
      default:
        state = state.copyWith(
          connection: FeedConnection.reconnecting,
          feedReady: true,
        );
    }
  }

  void _stop(TeamFailure failure) {
    unawaited(_subscription?.cancel());
    _subscription = null;
    state = state.copyWith(failure: failure);
  }

  /// Projeyi yeniden okur. Uçuştaki okuma varsa bitince bir kez daha okur;
  /// dönen gelecek o son okuma bitince tamamlanır.
  Future<void> reload() {
    if (_terminal) return Future.value();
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
      try {
        final project = await _gateway.getProject(projectId);
        if (!ref.mounted || _terminal) return;
        final rejection = state.retryRejection;
        final stale =
            rejection != null &&
            (project.phase != TeamPhase.failed ||
                project.jobs.lastOrNull?.id != rejection.jobId);
        state = state.copyWith(
          project: project,
          failure: null,
          retryRejection: stale ? null : rejection,
        );
      } on TeamException catch (e) {
        if (!ref.mounted) return;
        switch (e.failure) {
          case Unauthorized() || NotConfigured():
            _stop(e.failure);
            return;
          default:
            // Proje elimizdeyse eskisi kalır; akış şeridi bağlantıyı anlatır.
            if (state.project == null) {
              state = state.copyWith(failure: e.failure);
            }
        }
      } on Object catch (e) {
        if (!ref.mounted) return;
        if (kDebugMode) debugPrint('project load: $e');
        if (state.project == null) {
          state = state.copyWith(failure: const Unexpected('project'));
        }
      }
    } while (_loadAgain && !_terminal && ref.mounted);
  }

  /// Kapıdaki işi onaylar. Hızlı çift dokunuşta yalnız ilki gider.
  Future<ActionOutcome> approve() => _run(DetailAction.approve, (g, p) {
    final job = gateJob(p);
    return job == null ? null : g.decide(job.id, approve: true);
  }, staleOnReject: true);

  /// Kapıdaki işi gerekçeyle reddeder.
  Future<ActionOutcome> reject(String note) => _run(DetailAction.reject, (
    g,
    p,
  ) {
    final job = gateJob(p);
    return job == null ? null : g.decide(job.id, approve: false, note: note);
  }, staleOnReject: true);

  /// "Düzelt": kapıdaki işi notla yeniden yazdırır (`action: "revise"`).
  /// Köprünün reddi (`409 "Bu kapıda düzeltme istenemez."`) ekrana döner.
  Future<ActionOutcome> revise(String note) =>
      _run(DetailAction.revise, (g, p) {
        final job = gateJob(p);
        return job == null ? null : g.revise(job.id, note: note);
      });

  /// Yol haritasına istek ya da ([refSeq] ile) birleşmiş işe düzeltme ekler.
  /// [overrideReason] yalnız kullanıcının verdiği gerekçeyle, sınır aşımı
  /// yanıtından sonra bir kez gönderilir. `201` sonrası gövde çözülemese de
  /// istek başarılıdır.
  Future<ActionOutcome> addRequest(
    String text, {
    int? refSeq,
    String? overrideReason,
  }) => _run(
    DetailAction.request,
    (g, p) => g.addRequest(
      p.id,
      text,
      refSeq: refSeq,
      overrideReason: overrideReason,
    ),
  );

  /// Projenin son (düşen ya da iptal edilen) işini yeniden sıraya koyar.
  /// [note] yalnız son iş [takesRetryNote] iken gider (MA-2, F1-UU2);
  /// düzeltmeye mi gideceğine köprü karar verir, yeni iş
  /// [ActionDone.value]'dadır. Köprü reddederse metni
  /// [ProjectDetailState.retryRejection]'da kalır.
  Future<ActionOutcome> retry({String? note}) async {
    String? jobId;
    final outcome = await _run(DetailAction.retry, (g, p) {
      final job = p.jobs.lastOrNull;
      if (job == null) return null;
      jobId = job.id;
      return g.retry(job.id, note: takesRetryNote(job) ? note : null);
    });
    if (!ref.mounted) return outcome;
    switch (outcome) {
      case ActionDone():
        state = state.copyWith(retryRejection: null);
      case ActionFailed(failure: Rejected(:final message)):
        if (jobId case final id?) {
          state = state.copyWith(retryRejection: (jobId: id, message: message));
        }
      default:
        break;
    }
    return outcome;
  }

  /// Koşan ya da sıradaki işi iptal eder.
  Future<ActionOutcome> cancel() => _run(DetailAction.cancel, (g, p) {
    final job = activeJob(p);
    return job == null ? null : g.cancel(job.id);
  });

  /// Projeyi listeden kaldırır (arşivler). Gönderim anında süren iş varsa
  /// (onay sayfası açıkken iş başladıysa) gönderilmez.
  Future<ActionOutcome> archive() => _run(
    DetailAction.archive,
    (g, p) => activeJob(p) != null ? null : g.archiveProject(p.id),
  );

  /// Bekleyen yol haritası maddesini çıkarır. Köprü reddederse (`409`, `404`)
  /// metni ekrana döner ve liste yeniden okunur.
  Future<ActionOutcome> dropFeature(int seq) =>
      _run(DetailAction.drop, (g, p) => g.dropFeature(p.id, seq));

  /// Eylemi yürütür. Başarıda [ProjectDetailState.busyAction] yeniden okuma
  /// bitene dek dolu kalır: ekran eski durumla ikinci istek gönderemez.
  Future<ActionOutcome> _run(
    DetailAction action,
    Future<Object?>? Function(TeamGateway gateway, TeamProject project) call, {
    bool staleOnReject = false,
  }) async {
    final project = state.project;
    if (state.busyAction != null || _terminal || project == null) {
      return const ActionIgnored();
    }
    state = state.copyWith(busyAction: action);
    var holdUntilReload = false;
    try {
      final request = call(_gateway, project);
      if (request == null) {
        unawaited(reload());
        return const ActionIgnored();
      }
      final value = await request;
      holdUntilReload = true;
      unawaited(
        reload().whenComplete(() {
          if (ref.mounted) state = state.copyWith(busyAction: null);
        }),
      );
      return ActionDone(value);
    } on TeamException catch (e) {
      if (!ref.mounted) return ActionFailed(e.failure);
      switch (e.failure) {
        case Unauthorized() || NotConfigured():
          _stop(e.failure);
          return const ActionIgnored();
        case Rejected() when staleOnReject:
          unawaited(reload());
          return const ActionIgnored();
        case Rejected():
          unawaited(reload());
          return ActionFailed(e.failure);
        default:
          return ActionFailed(e.failure);
      }
    } on Object catch (e) {
      if (kDebugMode) debugPrint('project action ${action.name}: $e');
      return ActionFailed(Unexpected(action.name));
    } finally {
      if (ref.mounted && !holdUntilReload) {
        state = state.copyWith(busyAction: null);
      }
    }
  }
}

/// Doğrulaması düşen ve köprünün düzeltilebilir saydığı iş. Köprünün UserFix
/// kuralıyla aynıdır (MA-1 sözleşmesi): düşmüş, aşaması `verify`, maddeli ve
/// `quality.fixable == true`.
bool userFixable(TeamJob job) =>
    job.status == TeamJobStatus.failed &&
    job.stage == TeamStage.verify &&
    job.featureSeq != null &&
    job.quality?.fixable == true;

/// Düşen, maddeli ve dalı kayıtlı geliştirme işi (F1-UU2): not yazılırsa köprü
/// işi aynı dalda kurucu düzeltmesi olarak açar, yazılmazsa olduğu gibi
/// yineler. Dal depoda yoksa köprü notu yok sayar.
bool developNotable(TeamJob job) =>
    job.status == TeamJobStatus.failed &&
    job.stage == TeamStage.develop &&
    job.featureSeq != null &&
    (job.branch?.trim().isNotEmpty ?? false);

/// Yeniden denemesi not alan iş: not sayfası yalnız bunda açılır.
bool takesRetryNote(TeamJob job) => userFixable(job) || developNotable(job);

/// Koşan ya da sıradaki iş; yoksa null ("İşi iptal et" yalnız bu varken).
TeamJob? activeJob(TeamProject project) => project.jobs.lastWhereOrNull(
  (j) => j.status == TeamJobStatus.running || j.status == TeamJobStatus.queued,
);

/// P3 durumu, proje başına; ekran kapanınca akış kapanır.
final projectDetailProvider = NotifierProvider.autoDispose
    .family<ProjectDetailNotifier, ProjectDetailState, String>(
      ProjectDetailNotifier.new,
    );
