import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yapboz/services/firestore_personal_puzzles.dart';
import 'package:yapboz/services/personal_puzzles.dart';

PersonalPuzzle puzzle(String id, int time) => PersonalPuzzle(
  id: id,
  title: 'Yapbozum',
  pieces: 32,
  imageFile: '$id.jpg',
  createdAt: DateTime.fromMillisecondsSinceEpoch(time),
);

void main() {
  for (final cloud in [false, true]) {
    test(
      '${cloud ? 'Firestore' : 'Local'} add, newest first, replace, remove',
      () async {
        SharedPreferences.setMockInitialValues({});
        final PersonalPuzzleRepository repo = cloud
            ? FirestorePersonalPuzzleRepository(
                'alice',
                FakeFirebaseFirestore(),
              )
            : LocalPersonalPuzzleRepository();
        await repo.add(puzzle('old', 1));
        await repo.add(puzzle('new', 3));
        await repo.add(puzzle('middle', 2));
        expect((await repo.list()).map((p) => p.id), ['new', 'middle', 'old']);
        expect((await repo.list()).first.toJson(), puzzle('new', 3).toJson());
        await repo.add(puzzle('old', 4));
        expect((await repo.list()).map((p) => p.id), ['old', 'new', 'middle']);
        await repo.remove('new');
        expect((await repo.list()).map((p) => p.id), ['old', 'middle']);
      },
    );
  }

  test('Firestore uses expected path and fields, isolates users', () async {
    final db = FakeFirebaseFirestore();
    final alice = FirestorePersonalPuzzleRepository('alice', db);
    final bob = FirestorePersonalPuzzleRepository('bob', db);
    await alice.add(puzzle('same', 1));
    expect(
      (await db.doc('users/alice/puzzles/same').get()).data(),
      puzzle('same', 1).toJson(),
    );
    expect(await bob.list(), isEmpty);
    await bob.add(puzzle('same', 2));
    await bob.remove('same');
    expect((await alice.list()).single.createdAt.millisecondsSinceEpoch, 1);
  });

  test('Firestore skips rejected records', () async {
    final db = FakeFirebaseFirestore();
    final repo = FirestorePersonalPuzzleRepository('alice', db);
    await repo.add(puzzle('valid', 1));
    await db.doc('users/alice/puzzles/bad').set({'title': 'Eksik'});
    await db.doc('users/alice/puzzles/bad-pieces').set({
      ...puzzle('bad-pieces', 2).toJson(),
      'pieces': 99,
    });
    await db.doc('users/alice/puzzles/bad-path').set({
      ...puzzle('bad-path', 3).toJson(),
      'imageFile': '../baska.jpg',
    });
    await db.doc('users/alice/puzzles/bad-time').set({
      ...puzzle('bad-time', 4).toJson(),
      'createdAt': 9000000000000000,
    });
    final ids = (await repo.list()).map((p) => p.id).toSet();
    expect(ids, {'valid', 'bad-time'});
    // Geçersiz tarih listeyi çökertmez, en eskiye düşer.
    expect((await repo.list()).last.id, 'bad-time');
  });
}
