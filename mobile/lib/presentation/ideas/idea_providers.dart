import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';

/// Fikir deposu; gerçeklemesi `app/bootstrap.dart` içinde bağlanır.
final ideaRepositoryProvider = Provider<IdeaRepository>(
  (ref) => throw UnimplementedError('ideaRepositoryProvider override edilmedi'),
);

final ideaListsProvider = StreamProvider<IdeaLists>(
  (ref) => ref.watch(ideaRepositoryProvider).watchLists(),
);

final ideaProvider = StreamProvider.autoDispose.family<Idea?, String>(
  (ref, id) => ref.watch(ideaRepositoryProvider).watchIdea(id),
);

final ideaHistoryProvider = StreamProvider.autoDispose
    .family<List<IdeaEvent>, String>(
      (ref, id) => ref.watch(ideaRepositoryProvider).watchHistory(id),
    );

final ideaDecisionProvider = StreamProvider.autoDispose
    .family<IdeaDecision?, String>(
      (ref, id) => ref.watch(ideaRepositoryProvider).watchDecision(id),
    );

/// Şimdiki an: hemen bir kez, sonra dakikada bir. Bekleme çipi buna bakar.
final nowProvider = StreamProvider<DateTime>((ref) async* {
  final clock = ref.watch(clockProvider);
  yield clock.now();
  yield* Stream.periodic(const Duration(minutes: 1), (_) => clock.now());
});
