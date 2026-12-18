import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/user_model.dart';

class AuthService {
  static Future<void>? _googleSignInInitialization;

  static Future<UserModel> login({
    required String userId,
    required String password,
    required String portal,
  }) async {
    final response = await _post(ApiConfig.loginUrl, {
      'user_id': userId,
      'password': password,
      'portal': portal,
    });
    final user = _userFromResponse(response, fallbackUserId: userId);
    await saveSession(user);
    return user;
  }

  static Future<UserModel?> loginWithGoogle() async {
    final UserCredential userCredential;
    if (kIsWeb) {
      try {
        userCredential = await FirebaseAuth.instance.signInWithPopup(
          GoogleAuthProvider(),
        );
      } on FirebaseAuthException catch (error) {
        if (error.code == 'popup-closed-by-user' ||
            error.code == 'cancelled-popup-request') {
          return null;
        }
        rethrow;
      }
    } else {
      await _ensureGoogleSignInInitialized();
      final GoogleSignInAccount googleAccount;
      try {
        googleAccount = await GoogleSignIn.instance.authenticate();
      } on GoogleSignInException catch (error) {
        if (error.code == GoogleSignInExceptionCode.canceled) return null;
        rethrow;
      }
      final googleIdToken = googleAccount.authentication.idToken;
      if (googleIdToken == null || googleIdToken.trim().isEmpty) {
        throw Exception('Google tidak memberikan ID token yang valid.');
      }
      final credential = GoogleAuthProvider.credential(
        idToken: googleIdToken,
      );
      userCredential = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );
    }

    final idToken = await userCredential.user?.getIdToken(true);
    if (idToken == null || idToken.trim().isEmpty) {
      throw Exception('Firebase tidak memberikan ID token yang valid.');
    }
    return loginWithGoogleIdToken(idToken: idToken);
  }

  static Future<UserModel> loginWithGoogleIdToken({
    required String idToken,
  }) async {
    final response = await _post(ApiConfig.googleLoginUrl, {
      'id_token': idToken,
    });
    final user = _userFromResponse(response, fallbackUserId: '');
    await saveSession(user);
    return user;
  }

  static Future<void> _ensureGoogleSignInInitialized() {
    return _googleSignInInitialization ??= GoogleSignIn.instance.initialize();
  }

  static Future<UserModel?> register({
    required String userId,
    String? name,
    String? email,
    required String password,
  }) async {
    final response = await _post(ApiConfig.registerUrl, {
      'user_id': userId,
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      'password': password,
    });
    return _optionalUserFromResponse(response, fallbackUserId: userId);
  }

  static Future<UserModel> updateUser({
    required int id,
    String? userId,
    String? name,
    String? email,
    String? oldPassword,
    String? newPassword,
  }) async {
    final body = <String, dynamic>{'id': id};
    if (userId != null) body['user_id'] = userId;
    if (name != null) body['name'] = name;
    if (email != null) body['email'] = email;
    if (oldPassword != null && oldPassword.isNotEmpty) {
      body['old_password'] = oldPassword;
    }
    if (newPassword != null && newPassword.isNotEmpty) {
      body['new_password'] = newPassword;
    }
    final response = await _post(ApiConfig.updateUserUrl, body);
    final current = await getSession();
    final responseUser = _optionalUserFromResponse(
      response,
      fallbackUserId: userId ?? current?.userId ?? '',
    );
    final responseUserId = responseUser?.userId;
    final responseName = responseUser?.name;
    final responseEmail = responseUser?.email;
    final responseHakAkses = responseUser?.hakAkses;
    final responseProvider = responseUser?.authProvider;
    final updatedUser = UserModel(
      id: responseUser != null && responseUser.id > 0 ? responseUser.id : id,
      userId: responseUserId != null && responseUserId.isNotEmpty
          ? responseUserId
          : userId ?? current?.userId ?? '',
      name: responseName != null && responseName.isNotEmpty
          ? responseName
          : name ?? current?.name ?? '',
      email: responseEmail != null && responseEmail.isNotEmpty
          ? responseEmail
          : email ?? current?.email ?? '',
      hakAkses: responseHakAkses != null && responseHakAkses != 0
          ? responseHakAkses
          : current?.hakAkses ?? responseHakAkses ?? 0,
      authProvider:
          responseProvider != null &&
              responseProvider.isNotEmpty &&
              responseProvider != 'local'
          ? responseProvider
          : current?.authProvider ?? responseProvider ?? 'local',
    );
    await saveSession(updatedUser);
    return updatedUser;
  }

  static Future<void> saveSession(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setInt('userDbId', user.id);
    await prefs.setString('userId', user.userId);
    await prefs.setString('userName', user.name);
    await prefs.setString('userEmail', user.email);
    await prefs.setInt('userHakAkses', user.hakAkses);
    await prefs.setString('authProvider', user.authProvider);
    await prefs.setString(
      'user',
      user.name.trim().isNotEmpty ? user.name : user.userId,
    );
    await prefs.remove('pass');
  }

  static Future<UserModel?> getSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('isLoggedIn') ?? false)) return null;

    return UserModel(
      id: prefs.getInt('userDbId') ?? 0,
      userId: prefs.getString('userId') ?? '',
      name:
          prefs.getString('userName') ??
          prefs.getString('user') ??
          prefs.getString('userId') ??
          '',
      email: prefs.getString('userEmail') ?? '',
      hakAkses: prefs.getInt('userHakAkses') ?? 0,
      authProvider: prefs.getString('authProvider') ?? 'local',
    );
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);
    for (final key in [
      'userDbId',
      'userId',
      'userName',
      'userEmail',
      'userHakAkses',
      'authProvider',
      'user',
      'pass',
      'cartIds',
    ]) {
      await prefs.remove(key);
    }
  }

  static Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      await _ensureGoogleSignInInitialized();
      await GoogleSignIn.instance.signOut();
    }
    await clearSession();
  }

  static Future<Map<String, dynamic>> _post(
    String url,
    Map<String, dynamic> body,
  ) async {
    final http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(url),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw Exception('Koneksi ke server terlalu lama. Silakan coba lagi.');
    } on http.ClientException {
      throw Exception(
        'Tidak dapat terhubung ke server autentikasi. Periksa server lokal.',
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'Server autentikasi gagal memproses permintaan '
          '(HTTP ${response.statusCode}).',
        );
      }
      throw Exception('Respons server autentikasi bukan JSON yang valid.');
    }

    if (decoded is! Map) {
      throw Exception('Format respons server autentikasi tidak sesuai.');
    }
    final json = Map<String, dynamic>.from(decoded);
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        json['status'] != 'ok') {
      final message = json['message'];
      if (message is String && message.trim().isNotEmpty) {
        throw Exception(message);
      }
      throw Exception(
        'Permintaan autentikasi gagal (HTTP ${response.statusCode}).',
      );
    }
    return json;
  }

  static UserModel _userFromResponse(
    Map<String, dynamic> response, {
    required String fallbackUserId,
  }) {
    final user = _optionalUserFromResponse(
      response,
      fallbackUserId: fallbackUserId,
    );
    if (user == null || user.id <= 0 || user.userId.isEmpty) {
      throw Exception('Data pengguna dari server tidak lengkap.');
    }
    return user;
  }

  static UserModel? _optionalUserFromResponse(
    Map<String, dynamic> response, {
    required String fallbackUserId,
  }) {
    dynamic userData = response['data'] ?? response['user'];
    if (userData is Map && userData['user'] is Map) {
      userData = userData['user'];
    }
    if (userData is! Map) {
      userData = _isUserPayload(response) ? response : null;
    }
    if (userData is! Map || !_isUserPayload(userData)) return null;

    final json = Map<String, dynamic>.from(userData);
    json.putIfAbsent('user_id', () => fallbackUserId);
    return UserModel.fromJson(json);
  }

  static bool _isUserPayload(Map<dynamic, dynamic> json) {
    return json.containsKey('id') ||
        json.containsKey('userDbId') ||
        json.containsKey('user_db_id') ||
        json.containsKey('id_user') ||
        json.containsKey('userId') ||
        json.containsKey('user_id') ||
        json.containsKey('username');
  }
}
