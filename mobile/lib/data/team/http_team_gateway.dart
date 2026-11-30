import 'dart:async';
import 'dart:convert';

import 'package:founder_os/data/team/sse_parser.dart';
import 'package:founder_os/domain/team/bridge_settings.dart';
import 'package:founder_os/domain/team/digest.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_gateway.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:http/http.dart' as http;

/// [TeamGateway]'in köprüye HTTP ve SSE ile konuşan gerçeklemesi.
///
/// Adres ve belirteç her istekte [BridgeSettingsStore]'dan okunur; belirteç
/// yalnız `Authorization` başlığına yazılır, hata ve günlüğe girmez. Yalnız
/// okuma istekleri ve akış kendiliğinden yeniden bağlanır; karar, yeniden
/// deneme, iptal, arşivleme ve sınır aşma isteği asla yinelenmez.
class HttpTeamGateway implements TeamGateway {
  HttpTeamGateway(
    this._client,
    this._store, {
    this.timeout = const Duration(seconds: 15),
    this.backoff = const [
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
      Duration(seconds: 15),
    ],
    Future<void> Function(Duration)? sleep,
  }) : _sleep = sleep; // ignore: prefer_initializing_formals

  final http.Client _client;
  final BridgeSettingsStore _store;
  final Duration timeout;

  /// Akış yeniden bağlanma aralıkları; sonuncusu sonsuza dek yinelenir.
  final List<Duration> backoff;

  /// Testler için bekleme; verilmezse iptal edilebilir bir `Timer` kullanılır.
  final Future<void> Function(Duration)? _sleep;

  static const _json = {'Content-Type': 'application/json; charset=utf-8'};

  @override
  Future<List<TeamProjectSummary>> listProjects() async {
    final body = await _call('GET', '/api/projects');
    return _decode(() => decodeProjectList(jsonDecode(body)));
  }

  @override
  Future<List<TeamProjectSummary>> listArchivedProjects() async {
    final body = await _call('GET', '/api/projects?archived=true');
    return _decode(() => decodeProjectList(jsonDecode(body)));
  }

  @override
  Future<TeamProject> getProject(String id) async {
    final body = await _call('GET', '/api/projects/${Uri.encodeComponent(id)}');
    return _decode(() => decodeProject(_object(body)));
  }

  @override
  Future<TeamProject> createProject({
    required String id,
    required String name,
    required String idea,
    String? overrideReason,
    String? sourceIdeaId,
  }) async {
    final body = await _call(
      'POST',
      '/api/projects',
      body: {
        'id': id,
        'name': name,
        'idea': idea,
        'overrideReason': ?overrideReason,
        'sourceIdeaId': ?sourceIdeaId,
      },
    );
    return _decode(() => decodeProject(_object(body)));
  }

  @override
  Future<void> decide(String jobId, {required bool approve, String? note}) =>
      _call(
        'POST',
        '/api/jobs/${Uri.encodeComponent(jobId)}/decision',
        body: {'approve': approve, 'note': ?note},
      );

  @override
  Future<void> revise(String jobId, {required String note}) => _call(
    'POST',
    '/api/jobs/${Uri.encodeComponent(jobId)}/decision',
    body: {'action': 'revise', 'note': note},
  );

  @override
  Future<void> dropFeature(String projectId, int seq) => _call(
    'DELETE',
    '/api/projects/${Uri.encodeComponent(projectId)}/features/$seq',
  );

  @override
  Future<TeamFeature?> addRequest(
    String projectId,
    String text, {
    int? refSeq,
    String? overrideReason,
  }) async {
    final bytes = await _callBytes(
      'POST',
      '/api/projects/${Uri.encodeComponent(projectId)}/requests',
      body: {
        'text': text,
        'refSeq': ?refSeq,
        'overrideReason': ?overrideReason,
      },
    );
    // `201` geldi: istek köprüde. Gövde çözülemezse (geçersiz UTF-8 dahil)
    // başarı bozulmaz.
    try {
      return decodeFeature(_object(utf8.decode(bytes)));
    } on FormatException {
      return null;
    }
  }

  @override
  Future<TeamJob?> retry(String jobId, {String? note}) async {
    final trimmed = note?.trim();
    final bytes = await _callBytes(
      'POST',
      '/api/jobs/${Uri.encodeComponent(jobId)}/retry',
      body: trimmed == null || trimmed.isEmpty ? null : {'note': trimmed},
    );
    // `201` geldi: iş köprüde. Gövde çözülemezse başarı bozulmaz.
    try {
      return decodeJob(_object(utf8.decode(bytes)));
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> cancel(String jobId) =>
      _call('POST', '/api/jobs/${Uri.encodeComponent(jobId)}/cancel');

  @override
  Future<void> archiveProject(String id) =>
      _call('DELETE', '/api/projects/${Uri.encodeComponent(id)}');

  @override
  Future<List<Goal>?> listGoals() async {
    final String body;
    try {
      body = _text(
        await _callBytes('GET', '/api/goals', unsupportedOn404: true),
      );
    } on _Unsupported {
      return null;
    }
    return _decode(() => decodeGoalList(jsonDecode(body)));
  }

  @override
  Future<Goal> addGoal({
    required String title,
    required GoalHorizon horizon,
  }) async {
    final body = await _call(
      'POST',
      '/api/goals',
      body: {'title': title, 'horizon': horizon.name},
    );
    return _decode(() => decodeGoal(_object(body)));
  }

  @override
  Future<void> archiveGoal(String id) =>
      _call('POST', '/api/goals/${Uri.encodeComponent(id)}/archive');

  @override
  Future<Digest?> getDigest() async {
    final String body;
    try {
      body = _text(
        await _callBytes('GET', '/api/digest', unsupportedOn404: true),
      );
    } on _Unsupported {
      return null;
    }
    return _decode(() => decodeDigest(jsonDecode(body)));
  }

  @override
  Future<bool> health() async {
    final address = await _store.readAddress();
    if (address == null) return false;
    try {
      final response = await _client
          .get(Uri.parse('$address/api/health'))
          .timeout(timeout);
      return response.statusCode == 200;
    } on Object {
      return false;
    }
  }

  @override
  Future<int?> activeProjectLimit() async {
    final address = await _store.readAddress();
    if (address == null) return null;
    try {
      final response = await _client
          .get(Uri.parse('$address/api/health'))
          .timeout(timeout);
      if (response.statusCode != 200) return null;
      final limit = _tryParse(response.bodyBytes)?['activeProjectLimit'];
      return limit is int && limit > 0 ? limit : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<String> pair(String baseUrl, String code) async {
    final address = normalizeBaseUrl(baseUrl);
    if (address == null) throw const TeamException(NotConfigured());
    final body = await _send(
      http.Request('POST', Uri.parse('$address/api/pair'))
        ..headers.addAll(_json)
        ..body = jsonEncode({'code': code}),
    );
    return _decode(() {
      final token = _object(body)['token'];
      if (token is! String || token.isEmpty) {
        throw const FormatException('Belirteç yok.');
      }
      return token;
    });
  }

  Future<String> _call(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async => _text(await _callBytes(method, path, body: body));

  /// [_call]'ın ham gövdesi: `2xx` gövdesinin çözülmesi çağırana kalır.
  /// [unsupportedOn404]: `404` köprünün ucu tanımadığı anlamına gelir
  /// (eski köprü); `_Unsupported` atılır.
  Future<List<int>> _callBytes(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool unsupportedOn404 = false,
  }) async {
    final settings = await _store.read();
    if (settings == null) throw const TeamException(NotConfigured());
    final request = http.Request(method, Uri.parse('${settings.baseUrl}$path'))
      ..headers['Authorization'] = 'Bearer ${settings.token}';
    if (body != null) {
      request.headers.addAll(_json);
      request.body = jsonEncode(body);
    }
    return _sendBytes(request, unsupportedOn404: unsupportedOn404);
  }

  /// `2xx` gövdesi metin olarak; geçersiz UTF-8 `Unexpected('format')`.
  String _text(List<int> bytes) => _decode(() => utf8.decode(bytes));

  Future<String> _send(http.Request request) async =>
      _text(await _sendBytes(request));

  Future<List<int>> _sendBytes(
    http.Request request, {
    bool unsupportedOn404 = false,
  }) async {
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(timeout),
      ).timeout(timeout);
    } on TeamException {
      rethrow;
    } on Object {
      throw const TeamException(Unreachable());
    }
    final code = response.statusCode;
    if (code >= 200 && code < 300) return response.bodyBytes;
    if (code == 404 && unsupportedOn404) throw const _Unsupported();
    throw TeamException(_failure(code, response.bodyBytes));
  }

  /// `400`/`403`/`404`/`409`: gövdede `error` metni ya da `rule` varsa
  /// `Rejected` (metin aynen); yoksa `Unexpected('<kod>')`, ekran çıplak kod
  /// yerine genel hata metnini gösterir.
  TeamFailure _failure(int code, List<int> bodyBytes) {
    if (code == 401) return const Unauthorized();
    if (code == 400 || code == 404 || code == 409 || code == 403) {
      final parsed = _tryParse(bodyBytes);
      final error = parsed?['error'];
      final rule = parsed?['rule'];
      final projectId = parsed?['projectId'];
      final message = error is String && error.trim().isNotEmpty ? error : null;
      if (message == null && rule is! String) return Unexpected('$code');
      return Rejected(
        message ?? '$code',
        rule: rule is String ? rule : null,
        activeNames: [
          if (parsed?['active'] case final List<Object?> active)
            for (final item in active)
              if (item is Map<String, Object?> && item['name'] is String)
                item['name'] as String,
        ],
        projectId: projectId is String ? projectId : null,
      );
    }
    return Unexpected('$code');
  }

  /// Akışta `404`: proje yok, akış biter. Bildirimci bunu `Rejected` ile
  /// tanır; gövdede metin yoksa da `Rejected` kalır.
  TeamFailure _streamGone(List<int> bodyBytes) =>
      switch (_failure(404, bodyBytes)) {
        final Rejected r => r,
        _ => const Rejected('404'),
      };

  Map<String, Object?>? _tryParse(List<int> bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      return decoded is Map<String, Object?> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  Map<String, Object?> _object(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Nesne bekleniyordu.');
    }
    return decoded;
  }

  T _decode<T>(T Function() decode) {
    try {
      return decode();
    } on FormatException {
      throw const TeamException(Unexpected('format'));
    }
  }

  @override
  Stream<TeamEvent> projectEvents(
    String projectId, {
    int afterGlobalId = 0,
    void Function()? onConnected,
  }) {
    var cancelled = false;
    var last = afterGlobalId;
    StreamSubscription<SseMessage>? current;
    Completer<void>? connection;
    Timer? backoffTimer;
    Completer<void>? backoffWait;
    late final StreamController<TeamEvent> controller;

    void fail(TeamFailure failure) {
      if (!controller.isClosed) controller.addError(TeamException(failure));
    }

    Future<void> run() async {
      var attempt = 0;
      while (!cancelled) {
        final settings = await _store.read();
        if (cancelled) return;
        if (settings == null) {
          fail(const NotConfigured());
          break;
        }
        var delivered = false;
        try {
          final request = http.Request(
            'GET',
            Uri.parse(
              '${settings.baseUrl}/api/projects/'
              '${Uri.encodeComponent(projectId)}/events',
            ),
          );
          request.headers['Authorization'] = 'Bearer ${settings.token}';
          request.headers['Accept'] = 'text/event-stream';
          if (last > 0) request.headers['Last-Event-ID'] = '$last';
          final response = await _client.send(request).timeout(timeout);
          if (cancelled) {
            unawaited(response.stream.listen((_) {}).cancel());
            return;
          }
          if (response.statusCode == 401) {
            unawaited(response.stream.listen((_) {}).cancel());
            fail(const Unauthorized());
            break;
          }
          if (response.statusCode == 404) {
            // Proje yok (ya da kaldırıldı): yeniden bağlanmak anlamsız.
            List<int> bytes;
            try {
              bytes = (await http.Response.fromStream(
                response,
              ).timeout(timeout)).bodyBytes;
            } on Object {
              bytes = const [];
            }
            if (cancelled) return;
            fail(_streamGone(bytes));
            break;
          }
          if (response.statusCode != 200) {
            unawaited(response.stream.listen((_) {}).cancel());
            fail(Unexpected('${response.statusCode}'));
          } else {
            final done = connection = Completer<void>();
            // Bağlantı açıldı: ekran şeridi olay beklemeden kalkabilir.
            if (!controller.isClosed) onConnected?.call();
            // Ping 15 sn'de bir gelir; çok daha uzun sessizlik kopuk bağlantıdır.
            final messages = parseSse(
              response.stream.timeout(
                timeout * 3,
                onTimeout: (sink) {
                  sink.addError(TimeoutException('akış sustu'));
                  sink.close();
                },
              ),
            );
            current = messages.listen(
              (message) {
                final event = _event(message);
                if (event == null || event.globalId <= last) return;
                last = event.globalId;
                delivered = true;
                if (!controller.isClosed) controller.add(event);
              },
              onError: (Object _) {
                fail(const Unreachable());
                if (!done.isCompleted) done.complete();
              },
              onDone: () {
                if (!done.isCompleted) done.complete();
              },
              cancelOnError: true,
            );
            await done.future;
            current = null;
            connection = null;
          }
        } on Object {
          if (cancelled) return;
          fail(const Unreachable());
        }
        if (cancelled) return;
        if (delivered) attempt = 0;
        final wait = backoff.isEmpty
            ? Duration.zero
            : backoff[attempt < backoff.length ? attempt : backoff.length - 1];
        attempt++;
        final sleep = _sleep;
        if (sleep != null) {
          await sleep(wait);
        } else {
          final waiting = backoffWait = Completer<void>();
          backoffTimer = Timer(wait, () {
            if (!waiting.isCompleted) waiting.complete();
          });
          await waiting.future;
          backoffTimer = null;
          backoffWait = null;
        }
      }
      if (!controller.isClosed) await controller.close();
    }

    controller = StreamController<TeamEvent>(
      onListen: () => unawaited(run()),
      onCancel: () {
        cancelled = true;
        current?.cancel();
        backoffTimer?.cancel();
        final sleeping = backoffWait;
        if (sleeping != null && !sleeping.isCompleted) sleeping.complete();
        final waiting = connection;
        if (waiting != null && !waiting.isCompleted) waiting.complete();
      },
    );
    return controller.stream;
  }

  TeamEvent? _event(SseMessage message) {
    try {
      final data = jsonDecode(message.data);
      if (data is! Map<String, Object?>) return null;
      return decodeEvent(data);
    } on FormatException {
      return null;
    }
  }
}

/// Köprü ucu tanımıyor (`404`); yalnız [HttpTeamGateway.listGoals] ve
/// [HttpTeamGateway.getDigest] yakalar.
class _Unsupported implements Exception {
  const _Unsupported();
}
