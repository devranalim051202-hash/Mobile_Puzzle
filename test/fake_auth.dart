import 'dart:async';

import 'package:yapboz/services/auth.dart';

class FakeAuthService implements AuthService {
  FakeAuthService({bool signedIn = false, this.nextError})
    : _user = signedIn
          ? const AppUser(uid: 'fake-user', email: 'oyuncu@example.com')
          : null;

  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _user;
  AuthException? nextError;
  Future<void>? requestDelay;
  final calls = <({String method, String? email, String? password})>[];

  @override
  Stream<AppUser?> get changes => _controller.stream;

  @override
  AppUser? get currentUser => _user;

  Future<void> _authenticate(
    String method,
    String email,
    String password,
  ) async {
    calls.add((method: method, email: email, password: password));
    final error = nextError;
    nextError = null;
    if (requestDelay != null) await requestDelay;
    if (error != null) throw error;
    _user = AppUser(uid: 'fake-user', email: email);
    _controller.add(_user);
  }

  @override
  Future<void> signIn(String email, String password) =>
      _authenticate('signIn', email, password);

  @override
  Future<void> register(String email, String password) =>
      _authenticate('register', email, password);

  @override
  Future<void> signOut() async {
    calls.add((method: 'signOut', email: null, password: null));
    _user = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
