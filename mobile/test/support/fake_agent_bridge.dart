import 'dart:async';

import 'package:founder_os/domain/brief/source_url.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';

/// Test köprüsü: çağrıları kaydeder; panoyu, seçilen dosyayı ve paylaşımları
/// test verir.
class FakeAgentBridge implements AgentBridge {
  FakeAgentBridge({
    this.clipboard,
    this.picked,
    this.initial,
    this.openResult = true,
  });

  /// Panodaki metin; [copyText] bunu değiştirir.
  String? clipboard;

  /// [pickJsonFile]'ın döndüreceği dosya (`null` = vazgeçildi).
  PickedFile? picked;

  /// Doğruysa [pickJsonFile] [PickedFileUnreadable] fırlatır.
  bool pickUnreadable = false;

  /// Doğruysa [pickJsonFile] [PickedFileTooLarge] fırlatır.
  bool pickTooLarge = false;

  /// [openExternal]'ın tam http(s) adres için sonucu.
  bool openResult;

  /// Soğuk başlangıç paylaşımı; [resetShare] bunu siler.
  IncomingShare? initial;

  final _shares = StreamController<IncomingShare>.broadcast();

  final List<String> shared = [];
  final List<String> copied = [];
  final List<Uri> opened = [];
  int clipboardReads = 0;
  int pickCount = 0;
  int resetCount = 0;

  /// [incomingShares] kaç kez çağrıldı (her çağrı yeni bir yerel abonelik).
  int incomingCalls = 0;

  /// Uygulama açıkken gelen bir paylaşımı yayar.
  void emitShare(IncomingShare share) => _shares.add(share);

  Future<void> dispose() => _shares.close();

  @override
  Future<void> shareText(String text) async => shared.add(text);

  @override
  Future<void> copyText(String text) async {
    copied.add(text);
    clipboard = text;
  }

  @override
  Future<String?> readClipboardText() async {
    clipboardReads++;
    return clipboard;
  }

  @override
  Future<PickedFile?> pickJsonFile() async {
    pickCount++;
    if (pickUnreadable) throw PickedFileUnreadable(picked?.name);
    if (pickTooLarge) throw PickedFileTooLarge(picked?.name);
    return picked;
  }

  @override
  Future<IncomingShare?> initialShare() async => initial;

  @override
  Stream<IncomingShare> incomingShares() {
    incomingCalls++;
    return _shares.stream;
  }

  @override
  Future<void> resetShare() async {
    resetCount++;
    initial = null;
  }

  @override
  Future<bool> openExternal(Uri uri) async {
    // Gerçek köprüyle aynı sözleşme: tam http(s) olmayan adres açılmaz.
    if (!isFullHttpUrl(uri.toString())) return false;
    opened.add(uri);
    return openResult;
  }
}
