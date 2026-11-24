import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/brief_extraction.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/import_flow.dart';
import 'package:founder_os/presentation/brief/import_sheet.dart';
import 'package:go_router/go_router.dart';

/// Gelen paylaşımı ("Paylaş → Founder OS") içe alır; uygulama kökünü sarar.
///
/// Açılışta bir kez `initialShare` (uygulama paylaşımla soğuk açıldıysa içerik
/// kaybolmaz), çalışırken `incomingShares` (her çağrı yeni bir yerel abonelik
/// açtığı için yalnız bir kez abone olunur). Her paylaşım sırayla işlenir:
/// başarıda dosyanın fikrine gidilir ve bildirim gösterilir, hatada A6 hatayla
/// açılır; işlendikten sonra `resetShare`.
class ShareListener extends ConsumerStatefulWidget {
  const ShareListener({required this.router, required this.child, super.key});

  /// Gezinme ve alt sayfa için kök navigator bağlamı buradan alınır (bu
  /// widget navigator'ın üstündedir).
  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<ShareListener> createState() => _ShareListenerState();
}

/// Navigator bağlamı için en fazla beklenen kare sayısı.
const _maxFrameWaits = 10;

class _ShareListenerState extends ConsumerState<ShareListener> {
  StreamSubscription<IncomingShare>? _subscription;

  /// Paylaşımlar birbirini beklemeden değil, sırayla işlenir.
  Future<void> _queue = Future.value();

  @override
  void initState() {
    super.initState();
    final bridge = ref.read(agentBridgeProvider);
    // Önce soğuk başlangıç paylaşımı sıraya girer: sıcak paylaşımın
    // `resetShare`'i onu okunmadan silemez. İşleme, navigator kurulunca.
    _enqueueTask(() async {
      final IncomingShare? initial;
      try {
        initial = await bridge.initialShare();
      } on Object catch (e) {
        debugPrint('share-initial: $e');
        return;
      }
      if (initial != null) await _handle(initial);
    });
    _subscription = bridge.incomingShares().listen(
      (share) => _enqueueTask(() => _handle(share)),
      onError: (Object e) => debugPrint('share-stream: $e'),
    );
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  /// İşi sıraya ekler; bir işin hatası sonrakileri durdurmaz.
  void _enqueueTask(Future<void> Function() task) {
    _queue = _queue
        .then((_) => mounted ? task() : null)
        .catchError((Object e) => debugPrint('share-queue: $e'));
  }

  /// Kök navigator bağlamı; ilk kare çizilmeden yoksa bir kare beklenir.
  Future<BuildContext?> _navigatorContext() async {
    for (var i = 0; i < _maxFrameWaits; i++) {
      final ctx = widget.router.routerDelegate.navigatorKey.currentContext;
      if (ctx != null) return ctx;
      await WidgetsBinding.instance.endOfFrame;
    }
    return widget.router.routerDelegate.navigatorKey.currentContext;
  }

  Future<void> _handle(IncomingShare share) async {
    final bridge = ref.read(agentBridgeProvider);
    ImportOutcome? outcome;
    Object? failure;
    try {
      outcome = switch (share) {
        SharedText(:final text) => await importBrief(
          ref,
          raw: text,
          via: ImportVia.share,
        ),
        SharedFile(:final text) => await importBrief(
          ref,
          raw: text,
          via: ImportVia.share,
        ),
        // Seçicinin ve çıkarıcının boyut hatasıyla aynı metin.
        SharedTooLarge() => const ImportFailed(ExtractionProblem(TooLarge())),
        SharedUnreadable() => const ImportFailed(ShareUnreadable()),
      };
    } on Object catch (e) {
      failure = e;
    } finally {
      try {
        await bridge.resetShare();
      } on Object catch (e) {
        debugPrint('share-reset: $e');
      }
    }
    if (!mounted) return;
    final ctx = await _navigatorContext();
    if (ctx == null || !ctx.mounted) {
      debugPrint('share: no navigator, result not shown');
      return;
    }
    final l = AppLocalizations.of(ctx);
    final messenger = ScaffoldMessenger.of(ctx);
    if (failure != null) {
      if (kDebugMode) debugPrint('share-import: $failure');
      showNotice(messenger, l.shareImportFailed('share-import'));
      return;
    }
    switch (outcome) {
      case ImportDone(:final ideaId):
        openImportedIdea(widget.router, ideaId);
        showNotice(messenger, l.importDone);
      case final ImportFailed failed:
        // Sayfa kapanana dek beklenmez; sonraki paylaşım işlenebilir.
        unawaited(showImportSheet(ctx, initial: failed));
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
