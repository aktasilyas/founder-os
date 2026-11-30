import 'package:founder_os/domain/team/digest.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Köprüye açılan kapı. Hatalar `TeamException` (içinde `TeamFailure`) olarak
/// atılır. Karar, yeniden deneme, iptal, arşivleme ve sınır aşma (`overrideReason`)
/// yalnız kullanıcı dokunuşundan çağrılır; hiçbiri kendiliğinden yinelenmez.
abstract interface class TeamGateway {
  Future<List<TeamProjectSummary>> listProjects();

  /// Arşivlenmiş projeler (`GET /api/projects?archived=true`, ARSIV-1). Sıra
  /// köprüden geldiği gibidir (oluşturma tarihine göre, yeniden eskiye);
  /// telefon yeniden sıralamaz. Hatalar [listProjects] ile aynıdır.
  Future<List<TeamProjectSummary>> listArchivedProjects();

  Future<TeamProject> getProject(String id);

  Future<TeamProject> createProject({
    required String id,
    required String name,
    required String idea,
    String? overrideReason,

    /// Projenin açıldığı fikir (RADAR-2); yalnız doluysa gövdeye girer.
    String? sourceIdeaId,
  });

  Future<void> decide(String jobId, {required bool approve, String? note});

  /// "Düzelt": kapıdaki işi nottan yeni bir düzeltme turuna çevirir
  /// (`action: "revise"`). [decide]'ın gövdesi değişmez.
  Future<void> revise(String jobId, {required String note});

  /// Başlamamış maddeyi yol haritasından çıkarır (`204`).
  Future<void> dropFeature(String projectId, int seq);

  /// Yol haritasına istek ekler; köprünün yarattığı maddeyi döner. Köprü
  /// `201` verdiyse istek kabul edilmiştir: gövde çözülemezse null döner,
  /// hata atılmaz (istek yinelenmemeli).
  Future<TeamFeature?> addRequest(
    String projectId,
    String text, {
    int? refSeq,
    String? overrideReason,
  });

  /// Son (düşen ya da iptal edilen) işi yeniden sıraya koyar; köprünün açtığı
  /// yeni işi döner. [note] doluysa JSON gövdede gider (`{"note": …}`), yoksa
  /// istek gövdesizdir. Düzeltmeye mi gideceğine köprü karar verir; telefon
  /// bunu dönen işin `stage`'inden anlar. `201` geldiyse istek kabul
  /// edilmiştir: gövde çözülemezse null döner, hata atılmaz.
  Future<TeamJob?> retry(String jobId, {String? note});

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

  /// Etkin hedefler (`GET /api/goals`). Köprü uçu tanımıyorsa (`404`, eski
  /// köprü) null döner: hedefler desteklenmiyor, bölüm gizlenir.
  Future<List<Goal>?> listGoals();

  /// Hedef ekler (`POST /api/goals`); köprünün yarattığı hedefi döner. Ufukta
  /// yer yoksa (`409`) ya da başlık geçersizse (`400`) `Rejected` (köprünün
  /// iletisi). Yalnız kullanıcı dokunuşundan çağrılır, yinelenmez.
  Future<Goal> addGoal({required String title, required GoalHorizon horizon});

  /// Hedefi arşivler (`POST /api/goals/{id}/archive`); zaten arşivliyse de
  /// başarılıdır.
  Future<void> archiveGoal(String id);

  /// Son 24 saat özeti (`GET /api/digest`, F1-2). Köprü uçu tanımıyorsa
  /// (`404`, eski köprü) null döner: özet desteklenmiyor, kart gizlenir.
  Future<Digest?> getDigest();

  Future<bool> health();

  /// `/api/health` yanıtındaki `activeProjectLimit`; eski köprüde, hatada ya da
  /// geçersiz sayıda null (çağıran [defaultActiveProjectLimit]'e düşer).
  Future<int?> activeProjectLimit();

  /// Eşleştirir ve belirteci döner.
  Future<String> pair(String baseUrl, String code);
}
