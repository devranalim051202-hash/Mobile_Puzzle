import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yapboz/services/firestore_progress.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirestoreProgressRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FirestoreProgressRepository('alice', firestore);
  });

  Future<Map<String, dynamic>?> raw(String uid, String id) async =>
      (await firestore.doc('users/$uid/progress/$id').get()).data();

  test('Missing document loads empty progress', () async {
    final progress = await repository.load('puzzle');
    expect(progress.placed, isEmpty);
    expect(progress.seconds, 0);
    expect(progress.completed, isFalse);
  });

  test('Missing fields use defaults', () async {
    await firestore.doc('users/alice/progress/puzzle').set({'completed': true});
    final progress = await repository.load('puzzle');
    expect(progress.placed, isEmpty);
    expect(progress.seconds, 0);
    expect(progress.completed, isTrue);
  });

  test('Save round-trips and writes the expected fields', () async {
    await repository.save('puzzle', {1, 4}, 23);
    final progress = await repository.load('puzzle');
    expect(progress.placed, {1, 4});
    expect(progress.seconds, 23);
    expect(progress.completed, isFalse);
    final data = (await raw('alice', 'puzzle'))!;
    expect(data['placed'], [1, 4]);
    expect(data['updatedAt'], isA<Timestamp>());
  });

  test('Completion survives save and reset', () async {
    await repository.markCompleted('puzzle');
    await repository.save('puzzle', {2}, 12);
    expect((await repository.load('puzzle')).completed, isTrue);
    await repository.reset('puzzle');
    expect((await repository.load('puzzle')).completed, isTrue);
  });

  test('Reset clears placed pieces and seconds', () async {
    await repository.save('puzzle', {1, 3}, 40);
    await repository.reset('puzzle');
    final progress = await repository.load('puzzle');
    expect(progress.placed, isEmpty);
    expect(progress.seconds, 0);
  });

  test('Users are isolated', () async {
    final other = FirestoreProgressRepository('bob', firestore);
    await repository.save('puzzle', {1}, 10);
    expect((await other.load('puzzle')).placed, isEmpty);
    await other.save('puzzle', {2}, 20);
    await other.markCompleted('puzzle');
    await other.reset('puzzle');
    final alice = await repository.load('puzzle');
    expect(alice.placed, {1});
    expect(alice.seconds, 10);
    expect(alice.completed, isFalse);
  });
}
