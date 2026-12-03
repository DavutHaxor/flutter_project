import 'package:flutter_test/flutter_test.dart';

import 'package:techblog/features/comments/data/reaction_repository.dart';
import 'package:techblog/features/comments/state/reactions_controller.dart';

class _FakeReactionRepository implements ReactionRepository {
  List<ReactionRow> rows = [];
  final calls = <String>[];
  bool fail = false;

  @override
  Future<List<ReactionRow>> fetchForPost(String postId) async => List.of(rows);

  @override
  Future<void> add({
    required String userId,
    required String postId,
    required String commentId,
    required String emoji,
  }) async {
    if (fail) throw Exception('offline');
    calls.add('+$commentId$emoji');
  }

  @override
  Future<void> remove({
    required String userId,
    required String commentId,
    required String emoji,
  }) async {
    if (fail) throw Exception('offline');
    calls.add('-$commentId$emoji');
  }
}

void main() {
  test('counts reactions per comment and marks mine', () async {
    final repo = _FakeReactionRepository()
      ..rows = const [
        ReactionRow('me', 'c1', '🔥'),
        ReactionRow('bob', 'c1', '🔥'),
        ReactionRow('bob', 'c1', '👍'),
        ReactionRow('ann', 'c2', '😂'),
      ];
    final c = ReactionsController(postId: 'p', repository: repo);
    await c.load('me');

    // Fixed emoji order, not insertion order.
    expect(c.countsFor('c1'), {'👍': 1, '🔥': 2});
    expect(c.countsFor('c2'), {'😂': 1});
    expect(c.reacted('c1', '🔥'), isTrue);
    expect(c.reacted('c1', '👍'), isFalse);
  });

  test('toggle adds then removes; zero counts disappear', () async {
    final repo = _FakeReactionRepository();
    final c = ReactionsController(postId: 'p', repository: repo);
    await c.load('me');

    await c.toggle('c1', '❤️');
    expect(c.countsFor('c1'), {'❤️': 1});
    expect(c.reacted('c1', '❤️'), isTrue);

    await c.toggle('c1', '❤️');
    expect(c.countsFor('c1'), isEmpty);
    expect(repo.calls, ['+c1❤️', '-c1❤️']);
  });

  test('rolls back when saving fails', () async {
    final repo = _FakeReactionRepository()..fail = true;
    final c = ReactionsController(postId: 'p', repository: repo);
    await c.load('me');

    await expectLater(c.toggle('c1', '😮'), throwsException);
    expect(c.countsFor('c1'), isEmpty);
    expect(c.reacted('c1', '😮'), isFalse);
  });

  test('does nothing when signed out', () async {
    final repo = _FakeReactionRepository();
    final c = ReactionsController(postId: 'p', repository: repo);
    await c.load(null);
    await c.toggle('c1', '👍');
    expect(repo.calls, isEmpty);
  });
}
