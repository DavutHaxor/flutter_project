import 'package:flutter/foundation.dart';

import '../data/vote_repository.dart';

// ============================================================
// 🔼 VOTES CONTROLLER — post scores and the user's own votes
// ============================================================
class VotesController extends ChangeNotifier {
  VotesController({VoteRepository? repository})
      : _repo = repository ?? const VoteRepository();

  final VoteRepository _repo;

  /// postId -> score (upvotes - downvotes). Missing = 0.
  Map<String, int> scores = {};

  /// postId -> +1 / -1 for the signed-in user. Missing = no vote.
  Map<String, int> myVotes = {};
  String? _userId;

  int scoreOf(String postId) => scores[postId] ?? 0;
  int myVoteOn(String postId) => myVotes[postId] ?? 0;

  /// Upvoted post ids (replaces the old "liked" list).
  Iterable<String> get upvotedIds =>
      myVotes.entries.where((e) => e.value > 0).map((e) => e.key);

  Future<void> loadScores() async {
    try {
      scores = await _repo.fetchScores();
      notifyListeners();
    } catch (_) {
      // Scores are decorative; keep the last known values.
    }
  }

  /// Switches to [userId] (null = signed out) and loads their votes.
  Future<void> setUser(String? userId) async {
    _userId = userId;
    myVotes = {};
    notifyListeners();
    if (userId == null) return;
    final votes = await _repo.fetchMyVotes(userId);
    if (_userId != userId) return; // user changed while loading
    myVotes = votes;
    notifyListeners();
  }

  /// Reddit behaviour: pressing the same arrow again clears the vote.
  Future<void> upvote(String postId) => _vote(postId, 1);
  Future<void> downvote(String postId) => _vote(postId, -1);

  Future<void> _vote(String postId, int pressed) async {
    final userId = _userId;
    if (userId == null) return;

    final before = myVoteOn(postId);
    final after = before == pressed ? 0 : pressed;
    _apply(postId, before, after);
    try {
      await _repo.setVote(userId, postId, after);
    } catch (_) {
      if (_userId == userId) _apply(postId, after, before); // roll back
      rethrow;
    }
  }

  void _apply(String postId, int from, int to) {
    if (to == 0) {
      myVotes.remove(postId);
    } else {
      myVotes[postId] = to;
    }
    scores[postId] = scoreOf(postId) - from + to;
    notifyListeners();
  }

  /// Drops a post that no longer exists.
  void forget(String postId) {
    final a = myVotes.remove(postId) != null;
    final b = scores.remove(postId) != null;
    if (a || b) notifyListeners();
  }
}
