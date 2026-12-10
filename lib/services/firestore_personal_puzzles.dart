import 'package:cloud_firestore/cloud_firestore.dart';

import 'personal_puzzles.dart';

class FirestorePersonalPuzzleRepository implements PersonalPuzzleRepository {
  FirestorePersonalPuzzleRepository(String uid, [FirebaseFirestore? firestore])
    : _puzzles = (firestore ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(uid)
          .collection('puzzles');

  final CollectionReference<Map<String, dynamic>> _puzzles;
  final Map<String, PersonalPuzzle?> _pending = {};

  @override
  Future<List<PersonalPuzzle>> list() async {
    // Pending writes must not turn a refresh into a wait for a server ack.
    // Otherwise fetch server data too, including records from another device.
    final snapshot = await _puzzles.get(
      GetOptions(
        source: _pending.isEmpty ? Source.serverAndCache : Source.cache,
      ),
    );
    final records = <String, PersonalPuzzle>{};
    for (final doc in snapshot.docs) {
      final puzzle = PersonalPuzzle.fromJson(doc.data());
      if (puzzle != null) records[doc.id] = puzzle;
    }
    for (final entry in _pending.entries) {
      if (entry.value == null) {
        records.remove(entry.key);
      } else {
        records[entry.key] = entry.value!;
      }
    }
    return records.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> add(PersonalPuzzle puzzle) async {
    _pending[puzzle.id] = puzzle;
    try {
      await _puzzles.doc(puzzle.id).set(puzzle.toJson());
    } finally {
      if (identical(_pending[puzzle.id], puzzle)) _pending.remove(puzzle.id);
    }
  }

  @override
  Future<void> remove(String id) async {
    _pending[id] = null;
    try {
      await _puzzles.doc(id).delete();
    } finally {
      if (_pending[id] == null) _pending.remove(id);
    }
  }
}
