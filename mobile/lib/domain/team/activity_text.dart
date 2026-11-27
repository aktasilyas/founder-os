import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/text_clip.dart';

/// "İnsan diliyle etkinlik" tablosunun her satırı (D-EKRANLAR). Türkçe cümleyi
/// sunum katmanı l10n ile kurar; domain yalnız türü ve argümanı verir.
enum ActivityKind {
  /// arg: sorgu.
  webSearch,

  /// arg: alan adı.
  webFetch,

  /// arg: dosya adı.
  fileRead,

  /// arg: dosya adı.
  fileWrite,

  /// arg: dosya adı.
  fileEdit,
  fileSearch,
  testsRun,
  analyzeRun,
  projectCreated,
  packagesFetched,

  /// Köprünün doğrulama satırı (`flutter pub get: geçti`); ajanın komutundan
  /// ayrı metin ister.
  packagesVerified,
  codeFormatted,

  /// arg: komutun ilk 40 karakteri.
  commandRun,

  /// arg: reddedilen aracın adı. Soluk gösterilir.
  denied,
  testsPassed,
  testsFailed,
  analyzePassed,
  analyzeFailed,

  /// arg: aşama adı (`research`, `scope`, `plan`, `develop`, `review`).
  stageFinished,

  /// Mimarın `spec` sonucu; arg: maddenin adı, bilinmiyorsa null.
  specWritten,

  /// Köprünün kendiliğinden birleştirmesi (K5); arg: maddenin adı (köprünün
  /// metninden).
  featureMerged,

  /// arg: kapı (`kapsam`, `plan`, `birlestirme`).
  awaitingGate,

  /// arg: kapı (`kapsam`, `plan`, `birlestirme`).
  userApproved,

  /// arg: kapı (`kapsam`, `plan`, `birlestirme`).
  userRejected,

  /// Kullanıcı kapıda "Düzelt" dedi; arg: notun ilk satırı (en çok 80
  /// karakter), not yoksa null.
  userRevised,

  /// Tanınmayan ya da olduğu gibi gösterilecek metin; arg: köprünün metni
  /// (en çok 80 karakter, hiçbir zaman boş değil).
  raw,
}

enum ActivityTense { past, present }

class ActivityText {
  const ActivityText(this.kind, {this.arg, this.tense = ActivityTense.past});

  final ActivityKind kind;
  final String? arg;

  /// Koşan işin son olayı şimdiki zamanla yazılır ("-dı" yerine "-yor").
  final ActivityTense tense;

  /// Reddedilen komut soluk gösterilir.
  bool get muted => kind == ActivityKind.denied;

  @override
  bool operator ==(Object other) =>
      other is ActivityText &&
      other.kind == kind &&
      other.arg == arg &&
      other.tense == tense;

  @override
  int get hashCode => Object.hash(kind, arg, tense);

  @override
  String toString() => 'ActivityText($kind, $arg, $tense)';
}

const _rawMax = 80;
const _commandMax = 40;

/// Köprünün ve kullanıcının olaylardaki ajan adları (rol değiller).
const bridgeAgent = 'kopru';
const userAgent = 'kullanici';

/// Köprü olayını [ActivityText]'e çevirir. Hiçbir girdide istisna atmaz;
/// tanınmayan metin `raw` olarak (en çok 80 karakter, boş değil) döner.
/// [featureTitles] (`featureTitles(project)`) `spec` sonucunda maddenin
/// adını verir; verilmezse cümle adsız kurulur.
ActivityText activityText(
  TeamEvent e, {
  ActivityTense tense = ActivityTense.past,
  Map<int, String> featureTitles = const {},
}) {
  final parsed = switch (e.type) {
    TeamEventType.tool => _tool(e.text),
    TeamEventType.result => _result(e, featureTitles),
    TeamEventType.gate => _gate(e.text),
    TeamEventType.status => _status(e),
    TeamEventType.message || TeamEventType.error => null,
    TeamEventType.unknown => null,
  };
  if (parsed != null) {
    return ActivityText(parsed.kind, arg: parsed.arg, tense: tense);
  }
  final firstLineOnly =
      e.type == TeamEventType.message || e.type == TeamEventType.error;
  return ActivityText(
    ActivityKind.raw,
    arg: _raw(e.text, firstLine: firstLineOnly),
    tense: tense,
  );
}

String _raw(String text, {bool firstLine = false}) {
  var source = text;
  if (firstLine) {
    source = text
        .split(RegExp(r'\r?\n'))
        .firstWhere((l) => l.trim().isNotEmpty, orElse: () => '');
  }
  final clipped = clipText(collapseSpaces(source), _rawMax);
  return clipped.isEmpty ? '…' : clipped;
}

typedef _Parsed = ({ActivityKind kind, String? arg});

_Parsed _of(ActivityKind kind, [String? arg]) => (kind: kind, arg: arg);

final _verifyLine = RegExp(
  r'^flutter (test|analyze|pub get): (geçti|başarısız.*)$',
);

_Parsed? _tool(String raw) {
  final text = raw.trim();
  final verify = _verifyLine.firstMatch(text);
  if (verify != null) {
    final passed = verify.group(2) == 'geçti';
    return switch (verify.group(1)) {
      'test' => _of(
        passed ? ActivityKind.testsPassed : ActivityKind.testsFailed,
      ),
      'analyze' => _of(
        passed ? ActivityKind.analyzePassed : ActivityKind.analyzeFailed,
      ),
      _ => passed ? _of(ActivityKind.packagesVerified) : null,
    };
  }
  final colon = text.indexOf(':');
  final name = colon < 0 ? text : text.substring(0, colon).trim();
  final arg = colon < 0 ? '' : text.substring(colon + 1).trim();
  if (arg.isEmpty) return null;
  return switch (name) {
    'WebSearch' => _of(ActivityKind.webSearch, arg),
    'WebFetch' => _domain(arg),
    'Read' => _file(ActivityKind.fileRead, arg),
    'Write' => _file(ActivityKind.fileWrite, arg),
    'Edit' || 'MultiEdit' => _file(ActivityKind.fileEdit, arg),
    'Glob' || 'Grep' => _of(ActivityKind.fileSearch),
    'Bash' || 'PowerShell' => _command(arg),
    'Reddedildi' => _of(ActivityKind.denied, arg),
    _ => null,
  };
}

_Parsed? _file(ActivityKind kind, String path) {
  final segments = path.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty);
  if (segments.isEmpty) return null;
  return _of(kind, segments.last);
}

_Parsed? _domain(String address) {
  var host = Uri.tryParse(address)?.host ?? '';
  if (host.isEmpty && !address.contains('://')) {
    host = Uri.tryParse('//$address')?.host ?? '';
  }
  return host.isEmpty ? null : _of(ActivityKind.webFetch, host);
}

final _testCommand = RegExp(r'^(flutter|dart)\s+test\b');
final _analyzeCommand = RegExp(r'^(flutter|dart)\s+analyze\b');
final _createCommand = RegExp(r'^flutter\s+create\b');
final _pubCommand = RegExp(r'^(flutter|dart)\s+pub\b');
final _formatCommand = RegExp(r'^dart\s+format\b');

_Parsed _command(String command) {
  if (_testCommand.hasMatch(command)) return _of(ActivityKind.testsRun);
  if (_analyzeCommand.hasMatch(command)) return _of(ActivityKind.analyzeRun);
  if (_createCommand.hasMatch(command)) return _of(ActivityKind.projectCreated);
  if (_pubCommand.hasMatch(command)) return _of(ActivityKind.packagesFetched);
  if (_formatCommand.hasMatch(command)) return _of(ActivityKind.codeFormatted);
  return _of(
    ActivityKind.commandRun,
    String.fromCharCodes(collapseSpaces(command).runes.take(_commandMax)),
  );
}

const _finishedStages = {
  TeamStage.research,
  TeamStage.scope,
  TeamStage.plan,
  TeamStage.develop,
  TeamStage.review,
};

_Parsed? _result(TeamEvent e, Map<int, String> titles) {
  if (e.stage == TeamStage.spec) {
    final seq = e.featureSeq;
    final title = seq == null ? null : titles[seq]?.trim();
    return _of(
      ActivityKind.specWritten,
      title == null || title.isEmpty ? null : title,
    );
  }
  return _finishedStages.contains(e.stage)
      ? _of(ActivityKind.stageFinished, e.stage.name)
      : null;
}

const _gates = {'kapsam', 'plan', 'birlestirme'};

_Parsed? _gate(String text) {
  final gate = text.trim();
  return _gates.contains(gate) ? _of(ActivityKind.awaitingGate, gate) : null;
}

/// Köprünün K5 birleştirme metni: `"<Maddenin adı> ana dala birleştirildi."`.
const _mergedSuffix = ' ana dala birleştirildi.';

_Parsed? _status(TeamEvent e) {
  if (e.agent == bridgeAgent) return _merged(e);
  if (e.agent != userAgent) return null;
  final gate = switch (e.stage) {
    TeamStage.scope => 'kapsam',
    TeamStage.plan => 'plan',
    TeamStage.review => 'birlestirme',
    _ => null,
  };
  if (gate == null) return null;
  final text = e.text.trim();
  if (text.startsWith('Onaylandı')) return _of(ActivityKind.userApproved, gate);
  if (text.startsWith('Reddedildi')) {
    return _of(ActivityKind.userRejected, gate);
  }
  if (text.startsWith(_revisedPrefix)) {
    final colon = text.indexOf(':');
    final note = colon < 0 ? '' : text.substring(colon + 1);
    final first = _raw(note, firstLine: true);
    return _of(ActivityKind.userRevised, first == '…' ? null : first);
  }
  return null;
}

/// Köprünün "Düzelt" satırı: `"Düzeltme istendi: <not>"`.
const _revisedPrefix = 'Düzeltme istendi';

_Parsed? _merged(TeamEvent e) {
  if (e.stage != TeamStage.merge) return null;
  final text = e.text.trim();
  if (!text.endsWith(_mergedSuffix)) return null;
  final title = collapseSpaces(
    text.substring(0, text.length - _mergedSuffix.length),
  );
  return title.isEmpty ? null : _of(ActivityKind.featureMerged, title);
}
