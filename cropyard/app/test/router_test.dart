import 'package:cropyard/core/routing/app_router.dart';
import 'package:cropyard/core/session/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('language first', () {
    final s = Session(firebaseReady: false);
    expect(redirectFor('/', locale: null, session: s), '/language');
    expect(redirectFor('/language', locale: null, session: s), isNull);
  });

  test('without Firebase the owner shell opens directly (demo mode)', () {
    final s = Session(firebaseReady: false);
    expect(redirectFor('/', locale: const Locale('kn'), session: s), isNull);
    expect(redirectFor('/login', locale: const Locale('kn'), session: s), '/');
  });

  test('with Firebase and no user, sign-in is required', () {
    final s = Session(firebaseReady: true);
    expect(redirectFor('/', locale: const Locale('te'), session: s), '/login');
    expect(redirectFor('/farmers/x', locale: const Locale('te'), session: s), '/login');
    expect(redirectFor('/login', locale: const Locale('te'), session: s), isNull);
  });
}
