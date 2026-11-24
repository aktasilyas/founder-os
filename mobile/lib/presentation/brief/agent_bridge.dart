import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Başka uygulamadan "Paylaş → Founder OS" ile gelen içerik.
sealed class IncomingShare {
  const IncomingShare();
}

/// Düz metin paylaşımı (ör. ajanın yanıtı).
final class SharedText extends IncomingShare {
  const SharedText(this.text);

  final String text;
}

/// Dosya paylaşımı; içerik UTF-8 olarak okunmuştur.
final class SharedFile extends IncomingShare {
  const SharedFile(this.name, this.text);

  final String name;
  final String text;
}

/// Paylaşım geldi ama okunamadı (desteklenmeyen tür, UTF-8 değil, dosya
/// açılamadı).
final class SharedUnreadable extends IncomingShare {
  const SharedUnreadable();
}

/// Paylaşılan içerik okuma sınırını (1 MB + BOM payı) aştı; sınırın ötesi hiç
/// okunmadı.
final class SharedTooLarge extends IncomingShare {
  const SharedTooLarge();
}

/// Dosya seçicide seçilen dosya; içerik UTF-8 olarak okunmuştur. Boyut sınırını
/// `extractBriefJson` denetler.
final class PickedFile {
  const PickedFile(this.name, this.text);

  final String name;
  final String text;
}

/// Seçilen dosya okunamadı (UTF-8 değil ya da içerik alınamadı).
/// [AgentBridge.pickJsonFile] bunu fırlatır; vazgeçmek ise `null` döner.
final class PickedFileUnreadable implements Exception {
  const PickedFileUnreadable([this.name]);

  final String? name;

  @override
  String toString() => 'PickedFileUnreadable($name)';
}

/// Seçilen dosya okuma sınırını (1 MB + BOM payı) aştı; dosya okunmadı.
/// [AgentBridge.pickJsonFile] bunu fırlatır.
final class PickedFileTooLarge implements Exception {
  const PickedFileTooLarge([this.name]);

  final String? name;

  @override
  String toString() => 'PickedFileTooLarge($name)';
}

/// Ajanla tek köprü: paylaşım sayfası, pano, dosya seçici, paylaşım hedefi ve
/// dış tarayıcı (KAPSAM §5.1-§5.2). Gerçeklemesi `app/` içinde bağlanır.
abstract interface class AgentBridge {
  /// Android paylaşım sayfasını metinle açar.
  Future<void> shareText(String text);

  /// Metni panoya kopyalar.
  Future<void> copyText(String text);

  /// Panodaki metin; pano boşsa ya da metin değilse `null`.
  Future<String?> readClipboardText();

  /// `.json`/`.txt` dosyası seçtirir; vazgeçilirse `null`, okunamazsa
  /// [PickedFileUnreadable], sınırı aşarsa [PickedFileTooLarge] fırlatır.
  Future<PickedFile?> pickJsonFile();

  /// Uygulamayı açan (soğuk başlangıç) paylaşım; [resetShare] çağrılana dek
  /// aynı değeri döner.
  Future<IncomingShare?> initialShare();

  /// Uygulama açıkken gelen paylaşımlar.
  Stream<IncomingShare> incomingShares();

  /// Tüketilen paylaşımı unutur; sonra [initialShare] `null` döner.
  Future<void> resetShare();

  /// Adresi dış uygulamada (tarayıcı) açar. Tam bir http(s) adresi değilse
  /// (`isFullHttpUrl`) hiç denemeden `false`; açılamazsa da `false`.
  Future<bool> openExternal(Uri uri);
}

/// Ajan köprüsü; gerçeklemesi `app/bootstrap.dart` içinde bağlanır.
final agentBridgeProvider = Provider<AgentBridge>(
  (ref) => throw UnimplementedError('agentBridgeProvider override edilmedi'),
);
