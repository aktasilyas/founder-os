import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/presentation/common/action_error.dart';

void main() {
  test('StaleStateError bayat durumdur', () {
    expect(mapActionError(const StaleStateError('x')), isA<StaleIssue>());
  });

  test('InvalidTransitionError bayat durumdur', () {
    expect(
      mapActionError(
        const InvalidTransitionError(
          'x',
          IdeaStatus.pool,
          IdeaAction.startResearch,
        ),
      ),
      isA<StaleIssue>(),
    );
  });

  test('BriefStateError (dosya artık bekleyen değil) bayat durumdur', () {
    expect(
      mapActionError(const BriefStateError('s', BriefStatus.accepted)),
      isA<StaleIssue>(),
    );
  });

  test('NotFoundError bulunamadıdır', () {
    expect(mapActionError(const NotFoundError('x')), isA<NotFoundIssue>());
  });

  test(
    'diğer her şey (Error dahil) beklenmeyendir ve çağıranın kodunu taşır',
    () {
      final issue = mapActionError(StateError('x'), code: 'decide');
      expect(issue, isA<UnexpectedIssue>());
      expect((issue as UnexpectedIssue).code, 'decide');
      expect(
        mapActionError(Exception('y'), code: 'capture'),
        isA<UnexpectedIssue>(),
      );
    },
  );
}
