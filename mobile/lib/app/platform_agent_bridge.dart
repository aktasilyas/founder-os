import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:founder_os/domain/brief/brief_extraction.dart';
import 'package:founder_os/domain/brief/source_url.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// İçe alınacak dosyanın en fazla okunacak bayt sayısı: 1 MB sınırı BOM
/// atıldıktan sonra sayıldığı için (`extractBriefJson`) 3 bayt BOM payı.
/// Android tarafında `MainActivity.MAX_SHARE_BYTES` aynı değerdir.
const int maxImportReadBytes = maxBriefBytes + 3;

/// [AgentBridge]'in Android gerçeklemesi: `share_plus`, Flutter `Clipboard`,
/// `file_picker`, `url_launcher` ve paylaşım hedefi için `MainActivity`'deki
/// yerel kanal (`founder_os/share`). Yerel taraf hiçbir dosya yazmaz; içeriği
/// [maxImportReadBytes] sınırıyla belleğe okur. Cihazda denenir (M2 Görev 9);
/// mesaj eşlemesi [shareFromMessage] birim testlidir.
class PlatformAgentBridge implements AgentBridge {
  PlatformAgentBridge();

  static const _method = MethodChannel('founder_os/share');
  static const _events = EventChannel('founder_os/share/events');

  @override
  Future<void> shareText(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }

  @override
  Future<void> copyText(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  @override
  Future<String?> readClipboardText() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    return data?.text;
  }

  @override
  Future<PickedFile?> pickJsonFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json', 'txt'],
    );
    if (file == null) return null;
    final Uint8List? bytes;
    try {
      bytes = await readCapped(
        file.readAsByteStream(),
        cap: maxImportReadBytes,
        knownSize: file.lengthSync(),
      );
    } on Exception catch (e) {
      debugPrint('pickJsonFile okunamadi: $e');
      throw PickedFileUnreadable(file.name);
    }
    if (bytes == null) throw PickedFileTooLarge(file.name);
    final text = decodeUtf8OrNull(bytes);
    if (text == null) throw PickedFileUnreadable(file.name);
    return PickedFile(file.name, text);
  }

  @override
  Future<IncomingShare?> initialShare() async {
    try {
      return shareFromMessage(
        await _method.invokeMethod<Object?>('getInitialShare'),
      );
    } on PlatformException catch (e) {
      debugPrint('initialShare alinamadi: $e');
      return null;
    }
  }

  @override
  Stream<IncomingShare> incomingShares() => _events
      .receiveBroadcastStream()
      .map(shareFromMessage)
      .handleError((Object e) => debugPrint('paylasim akisi hatasi: $e'))
      .where((share) => share != null)
      .cast<IncomingShare>();

  @override
  Future<void> resetShare() async {
    await _method.invokeMethod<void>('reset');
  }

  @override
  Future<bool> openExternal(Uri uri) async {
    // Ajanın verdiği sourceUrl buraya gelir: yalnız tam http(s) adres açılır.
    if (!isSafeExternalLink(uri)) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException catch (e) {
      debugPrint('openExternal acilamadi: $e');
      return false;
    }
  }
}

/// Dış uygulamada açılabilecek link: yalnız tam http(s) adres
/// (`isFullHttpUrl`); `javascript:`, `intent:`, `file:`, `content:` reddedilir.
bool isSafeExternalLink(Uri uri) => isFullHttpUrl(uri.toString());

/// `MainActivity`'nin gönderdiği paylaşım mesajını [IncomingShare]'e çevirir.
/// `null` → paylaşım yok. Mesaj biçimi: `{kind: text, text}`,
/// `{kind: file, name, bytes}`, `{kind: tooLarge}`, `{kind: unreadable}`.
/// Beklenmeyen her biçim [SharedUnreadable] olur; hata atılmaz.
/// Yerel taraf yalnız başka uygulamanın `content://` adresini okur; `file://`,
/// `android.resource://` ya da bu uygulamanın kendi sağlayıcısı `unreadable`
/// gelir (özel dosyalar paylaşım diye okunmaz).
@visibleForTesting
IncomingShare? shareFromMessage(Object? message) {
  if (message == null) return null;
  if (message is! Map) return const SharedUnreadable();
  switch (message['kind']) {
    case 'text':
      final text = message['text'];
      return text is String ? SharedText(text) : const SharedUnreadable();
    case 'file':
      final bytes = message['bytes'];
      if (bytes is! Uint8List) return const SharedUnreadable();
      final name = message['name'];
      final text = decodeUtf8OrNull(bytes);
      if (text == null) return const SharedUnreadable();
      return SharedFile(
        name is String && name.isNotEmpty ? name : 'paylasim',
        text,
      );
    case 'tooLarge':
      return const SharedTooLarge();
    default:
      return const SharedUnreadable();
  }
}

/// Akışı en fazla [cap] bayta kadar okur; aşılırsa okumayı bırakıp `null`
/// döner. [knownSize] sınırı aşıyorsa akış hiç dinlenmez.
@visibleForTesting
Future<Uint8List?> readCapped(
  Stream<List<int>> stream, {
  required int cap,
  int? knownSize,
}) async {
  if (knownSize != null && knownSize > cap) return null;
  final builder = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    if (builder.length + chunk.length > cap) return null;
    builder.add(chunk);
  }
  return builder.takeBytes();
}

/// Baytları katı UTF-8 olarak çözer; geçersizse `null`. Baştaki BOM'u
/// `dart:convert` atar; kalsaydı `extractBriefJson` atardı.
@visibleForTesting
String? decodeUtf8OrNull(List<int> bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return null;
  }
}
