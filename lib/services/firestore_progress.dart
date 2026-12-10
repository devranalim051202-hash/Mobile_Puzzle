import 'package:cloud_firestore/cloud_firestore.dart';

import 'progress.dart';

class FirestoreProgressRepository implements ProgressRepository {
  FirestoreProgressRepository(String uid, [FirebaseFirestore? firestore])
    : _progress = (firestore ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(uid)
          .collection('progress');

  final CollectionReference<Map<String, dynamic>> _progress;

  @override
  Future<PuzzleProgress> load(String id) async {
    final data = (await _progress.doc(id).get()).data();
    if (data == null) return const PuzzleProgress();
    return PuzzleProgress(
      placed: (data['placed'] as List<dynamic>? ?? []).cast<int>().toSet(),
      seconds: data['seconds'] as int? ?? 0,
      completed: data['completed'] as bool? ?? false,
    );
  }

  @override
  Future<void> save(String id, Set<int> placed, int seconds) =>
      _progress.doc(id).set({
        'placed': placed.toList(),
        'seconds': seconds,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Future<void> markCompleted(String id) => _progress.doc(id).set({
    'completed': true,
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));

  @override
  Future<void> reset(String id) => _progress.doc(id).set({
    'placed': <int>[],
    'seconds': 0,
  }, SetOptions(merge: true));
}
