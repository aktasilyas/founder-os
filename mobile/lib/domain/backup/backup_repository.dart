/// Telefon veritabanının iç yedeği ve yeni dosyaya geri yükleme (YEDEK-T1).
library;

/// Ret ve hata türleri. Metin dosya yolu, kullanıcı klasörü ve satır içeriği
/// taşımaz (Y13).
enum BackupFailure {
  pathRejected,
  corrupt,
  foreignKey,
  unknownVersion,
  schemaMismatch,
  unreadable,
  publishFailed,
  eventWriteFailed,
}

final class BackupException implements Exception {
  const BackupException(this.failure);

  final BackupFailure failure;

  @override
  String toString() => 'BackupException(${failure.name})';
}

/// Yedek ve geri yükleme. Başarı yalnız tam sonuçta döner; dönen değer
/// üretilen veritabanı dosyasının yoludur. Hiçbir çağrı var olan bir dosyayı
/// ezmez, taşımaz ya da silmez.
abstract interface class BackupRepository {
  /// Canlı veritabanının tutarlı anlık görüntüsünü kökte yeni bir çalışma
  /// klasörüne yazar ve `backup.exported` olayını canlı veritabanına ekler.
  Future<String> exportBackup();

  /// [sourcePath] dosyasından kökte yeni bir çalışma klasörüne v5 veritabanı
  /// üretir. Kaynağa yazılmaz.
  Future<String> restoreToNewFile(String sourcePath);
}
