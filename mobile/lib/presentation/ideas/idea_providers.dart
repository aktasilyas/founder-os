import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/no_retry.dart';

/// Fikir deposu; gerçeklemesi `app/bootstrap.dart` içinde bağlanır.
final ideaRepositoryProvider = Provider<IdeaRepository>(
  (ref) => throw UnimplementedError('ideaRepositoryProvider override edilmedi'),
);

final ideaListsProvider = StreamProvider<IdeaLists>(
  (ref) => ref.watch(ideaRepositoryProvider).watchLists(),
  retry: noRetry,
);

final ideaProvider = StreamProvider.autoDispose.family<Idea?, String>(
  (ref, id) => ref.watch(ideaRepositoryProvider).watchIdea(id),
  retry: noRetry,
);

final ideaHistoryProvider = StreamProvider.autoDispose
    .family<List<IdeaEvent>, String>(
      (ref, id) => ref.watch(ideaRepositoryProvider).watchHistory(id),
      retry: noRetry,
    );

final ideaDecisionProvider = StreamProvider.autoDispose
    .family<IdeaDecision?, String>(
      (ref, id) => ref.watch(ideaRepositoryProvider).watchDecision(id),
      retry: noRetry,
    );

/// Şimdiki an: hemen bir kez, sonra dakikada bir; uygulama ön plana dönünce
/// (`AppLifecycleState.resumed`) dakika tikini beklemeden yeniden. Bekleme çipi
/// buna bakar.
final nowProvider = StreamProvider<DateTime>((ref) {
  final clock = ref.watch(clockProvider);
  final controller = StreamController<DateTime>();
  void emit() {
    if (!controller.isClosed) controller.add(clock.now());
  }

  emit();
  final timer = Timer.periodic(const Duration(minutes: 1), (_) => emit());
  final observer = _ResumeObserver(emit);
  WidgetsBinding.instance.addObserver(observer);
  ref.onDispose(() {
    timer.cancel();
    WidgetsBinding.instance.removeObserver(observer);
    unawaited(controller.close());
  });
  return controller.stream;
});

class _ResumeObserver with WidgetsBindingObserver {
  _ResumeObserver(this.onResumed);

  final VoidCallback onResumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onResumed();
  }
}
