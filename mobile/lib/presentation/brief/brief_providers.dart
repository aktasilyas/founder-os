import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/presentation/common/no_retry.dart';

/// Araştırma dosyası deposu; gerçeklemesi `app/bootstrap.dart` içinde bağlanır.
final briefRepositoryProvider = Provider<BriefRepository>(
  (ref) =>
      throw UnimplementedError('briefRepositoryProvider override edilmedi'),
);

/// Fikrin bu turdaki güncel dosyası (tur kuralı depoda).
final currentBriefProvider = StreamProvider.autoDispose
    .family<BriefRecord?, String>(
      (ref, ideaId) => ref.watch(briefRepositoryProvider).watchCurrent(ideaId),
      retry: noRetry,
    );

/// Gömülü varlık; arayüz metni değildir (AGENTS §7.5).
const researchPromptAsset = 'assets/agent/research_prompt_tr.txt';

/// Ajan istem şablonu (`assets/agent/research_prompt_tr.txt`). Önbelleği
/// provider tutar; `rootBundle`'ın küresel önbelleği kullanılmaz (önbellekteki
/// Future başka bir zonda tamamlanmış olabilir, testlerde hiç dönmez).
final researchPromptTemplateProvider = FutureProvider<String>(
  (ref) => rootBundle.loadString(researchPromptAsset, cache: false),
);
