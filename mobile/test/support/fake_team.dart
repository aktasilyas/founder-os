import 'package:founder_os/domain/team/bridge_settings.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_gateway.dart';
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
    return const [];
  }

  @override
  Future<TeamProject> getProject(String id) => throw UnimplementedError();

  @override
  Future<TeamProject> createProject({
    required String id,
    required String name,
    required String idea,
    String? overrideReason,
  }) => throw UnimplementedError();

  @override
  Future<void> decide(String jobId, {required bool approve, String? note}) =>
      throw UnimplementedError();

  @override
  Future<void> retry(String jobId) => throw UnimplementedError();

  @override
  Future<void> cancel(String jobId) => throw UnimplementedError();

  @override
  Future<void> archiveProject(String id) => throw UnimplementedError();

  @override
  Stream<TeamEvent> projectEvents(String projectId, {int afterGlobalId = 0}) =>
      throw UnimplementedError();
}
