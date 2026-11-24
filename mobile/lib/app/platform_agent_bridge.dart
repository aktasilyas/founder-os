import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// [AgentBridge]'in Android gerçeklemesi: `share_plus`, Flutter `Clipboard`,
/// `file_picker`, `receive_sharing_intent` ve `url_launcher`. Cihazda denenir
/// (M2 Görev 9); paylaşım eşlemesi [shareFromMedia] birim testlidir.
class PlatformAgentBridge implements AgentBridge {
  PlatformAgentBridge({ReceiveSharingIntent? sharing})
    : _sharing = sharing ?? ReceiveSharingIntent.instance;

  final ReceiveSharingIntent _sharing;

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
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } on Exception catch (e) {
      debugPrint('pickJsonFile okunamadı: $e');
      throw PickedFileUnreadable(file.name);
    }
    final text = decodeUtf8OrNull(bytes);
    if (text == null) throw PickedFileUnreadable(file.name);
    return PickedFile(file.name, text);
  }

  @override
  Future<IncomingShare?> initialShare() async =>
      shareFromMedia(await _sharing.getInitialMedia());

  @override
  Stream<IncomingShare> incomingShares() => _sharing
      .getMediaStream()
      .asyncMap(shareFromMedia)
      .where((share) => share != null)
      .cast<IncomingShare>();

  @override
  Future<void> resetShare() async {
    await _sharing.reset();
  }

  @override
  Future<bool> openExternal(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException catch (e) {
      debugPrint('openExternal açılamadı: $e');
      return false;
    }
  }
}

/// Eklentinin verdiği paylaşım listesini [IncomingShare]'e çevirir; liste boşsa
/// `null`. Birden çok öğe gelirse ilki alınır.
///
/// Eklenti metni (`EXTRA_TEXT`) ve dosyayı (`EXTRA_STREAM`, önbelleğe
/// kopyalanmış) aynı `path` alanında verir; `text` türünde var olan bir dosya
/// yolu dosya, değilse metin sayılır.
@visibleForTesting
Future<IncomingShare?> shareFromMedia(List<SharedMediaFile> media) async {
  if (media.isEmpty) return null;
  final item = media.first;
  switch (item.type) {
    case SharedMediaType.text:
      final file = File(item.path);
      if (file.isAbsolute && await file.exists()) {
        return _readSharedFile(file, item.mimeType);
      }
      return SharedText(item.path);
    case SharedMediaType.file:
      return _readSharedFile(File(item.path), item.mimeType);
    case SharedMediaType.image:
    case SharedMediaType.video:
    case SharedMediaType.url:
      return const SharedUnreadable();
  }
}

Future<IncomingShare> _readSharedFile(File file, String? mimeType) async {
  final name = file.uri.pathSegments.isEmpty
      ? file.path
      : file.uri.pathSegments.last;
  if (!_acceptedFile(name, mimeType)) return const SharedUnreadable();
  final Uint8List bytes;
  try {
    bytes = await file.readAsBytes();
  } on FileSystemException catch (e) {
    debugPrint('paylaşılan dosya okunamadı: $e');
    return const SharedUnreadable();
  }
  final text = decodeUtf8OrNull(bytes);
  return text == null ? const SharedUnreadable() : SharedFile(name, text);
}

bool _acceptedFile(String name, String? mimeType) {
  if (mimeType == null) {
    final lower = name.toLowerCase();
    return lower.endsWith('.json') || lower.endsWith('.txt');
  }
  return mimeType == 'application/json' || mimeType.startsWith('text/');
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
