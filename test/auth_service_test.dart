import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_a112415676/models/user_model.dart';
import 'package:uts_a112415676/services/auth_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'pass': 'legacy-secret'});
  });

  test(
    'saveSession persists profile metadata without a stored password',
    () async {
      const user = UserModel(
        id: 12,
        userId: 'kasir12',
        name: 'Kasir Dua Belas',
        email: 'kasir@example.com',
        hakAkses: 2,
        authProvider: 'local',
      );

      await AuthService.saveSession(user);
      final prefs = await SharedPreferences.getInstance();

      expect(prefs.getBool('isLoggedIn'), isTrue);
      expect(prefs.getInt('userDbId'), 12);
      expect(prefs.getString('userId'), 'kasir12');
      expect(prefs.getString('userName'), 'Kasir Dua Belas');
      expect(prefs.getString('userEmail'), 'kasir@example.com');
      expect(prefs.getInt('userHakAkses'), 2);
      expect(prefs.getString('authProvider'), 'local');
      expect(prefs.getString('user'), 'Kasir Dua Belas');
      expect(prefs.containsKey('pass'), isFalse);
      final session = await AuthService.getSession();
      expect(session?.id, user.id);
      expect(session?.userId, user.userId);
    },
  );

  test('UserModel parses server snake-case fields', () {
    final user = UserModel.fromJson({
      'id': '21',
      'user_id': 'kasir21',
      'name': 'Kasir Dua Puluh Satu',
      'email': 'kasir21@example.com',
      'hak_akses': '3',
      'auth_provider': 'local',
    });

    expect(user.id, 21);
    expect(user.userId, 'kasir21');
    expect(user.hakAkses, 3);
    expect(user.authProvider, 'local');
  });

  test('manual login includes the requested portal', () async {
    final client = MockClient((request) async {
      expect(request.url.path, endsWith('/login.php'));
      expect(jsonDecode(request.body), {
        'user_id': 'kasir.test',
        'password': '1234',
        'portal': 'kasir',
      });
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'data': {
            'id': 7,
            'user_id': 'kasir.test',
            'name': 'Kasir Test',
            'hak_akses': 2,
            'auth_provider': 'local',
          },
        }),
        200,
      );
    });

    final user = await http.runWithClient(
      () => AuthService.login(
        userId: 'kasir.test',
        password: '1234',
        portal: 'kasir',
      ),
      () => client,
    );

    expect(user.hakAkses, 2);
  });

  test(
    'Google login exchanges Firebase ID token with backend and saves session',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, endsWith('/google_login.php'));
        expect(jsonDecode(request.body), {'id_token': 'firebase-id-token'});
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': {
              'id': 42,
              'user_id': 'google.kasir',
              'name': 'Google Kasir',
              'email': 'kasir@example.com',
              'hak_akses': 2,
              'auth_provider': 'google',
            },
          }),
          200,
        );
      });

      final user = await http.runWithClient(
        () => AuthService.loginWithGoogleIdToken(idToken: 'firebase-id-token'),
        () => client,
      );

      expect(user.userId, 'google.kasir');
      expect(user.authProvider, 'google');
      expect((await AuthService.getSession())?.id, 42);
    },
  );

  test('clearSession removes authentication and cart keys', () async {
    await AuthService.saveSession(
      const UserModel(
        id: 1,
        userId: 'kasir',
        name: 'Kasir',
        email: '',
        hakAkses: 1,
        authProvider: 'local',
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('cartIds', ['1', '2']);

    await AuthService.clearSession();

    expect(prefs.getBool('isLoggedIn'), isFalse);
    expect(prefs.getString('userId'), isNull);
    expect(prefs.getString('user'), isNull);
    expect(prefs.getString('pass'), isNull);
    expect(prefs.getStringList('cartIds'), isNull);
  });
}
