import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Köprüye açılan kapı. Hatalar `TeamException` (içinde `TeamFailure`) olarak
/// atılır. Karar, yeniden deneme, iptal, arşivleme ve sınır aşma (`overrideReason`)
/// yalnız kullanıcı dokunuşundan çağrılır; hiçbiri kendiliğinden yinelenmez.
abstract interface class TeamGateway {
  Future<List<TeamProjectSummary>> listProjects();

  Future<TeamProject> getProject(String id);

  Future<TeamProject> createProject({
    required String id,
    required String name,
    required String idea,
    String? overrideReason,
  });

  Future<void> decide(String jobId, {required bool approve, String? note});

  Future<void> retry(String jobId);

  Future<void> cancel(String jobId);

  Future<void> archiveProject(String id);

  /// Projenin canlı akışı. Bağlantı kopunca kendisi yeniden bağlanır
  /// (`Last-Event-ID`); akış `globalId` > [afterGlobalId] olaylarını verir.
  /// [onConnected] her bağlantı açıldığında (olay gelmese de) çağrılır.
  Stream<TeamEvent> projectEvents(
    String projectId, {
    int afterGlobalId = 0,
    void Function()? onConnected,
  });

  Future<bool> health();

  /// `/api/health` yanıtındaki `activeProjectLimit`; eski köprüde, hatada ya da
  /// geçersiz sayıda null (çağıran [defaultActiveProjectLimit]'e düşer).
  Future<int?> activeProjectLimit();

  /// Eşleştirir ve belirteci döner.
  Future<String> pair(String baseUrl, String code);
}
