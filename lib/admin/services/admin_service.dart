import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../config/api_config.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../models/admin_models.dart';

class AdminService {
  static Future<AdminDashboardData> fetchDashboard() async {
    final json = await _request(ApiConfig.adminDashboardUrl);
    return AdminDashboardData.fromJson(json);
  }

  static Future<List<AdminProduk>> fetchProduk() async {
    final json = await _request(
      ApiConfig.adminProdukUrl,
      query: const {'action': 'list'},
    );
    return _listFrom(json, const [
      'produk',
      'products',
      'data',
    ]).map(AdminProduk.fromJson).toList();
  }

  static Future<void> saveProduk({
    required AdminJson payload,
    required String action,
    XFile? image,
  }) async {
    if (image == null) {
      await _request(
        ApiConfig.adminProdukUrl,
        method: 'POST',
        body: {'action': action, ...payload},
      );
      return;
    }

    final session = await _adminSession();
    final uri = Uri.parse(ApiConfig.adminProdukUrl);
    final bytes = await image.readAsBytes();
    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll(_headers(session))
      ..fields.addAll({
        'action': action,
        for (final entry in payload.entries)
          entry.key: entry.value?.toString() ?? '',
      })
      ..files.add(
        http.MultipartFile.fromBytes(
          'gambar_file',
          bytes,
          filename: image.name,
        ),
      );
    final response = await _sendMultipart(request, 'penyimpanan produk');
    _validateResponse(response, 'penyimpanan produk');
  }

  static Future<void> deleteProduk(String kdBrg) async {
    await _request(
      ApiConfig.adminProdukUrl,
      method: 'POST',
      body: {'action': 'delete', 'kd_brg': kdBrg},
    );
  }

  static Future<AdminKonsumenData> fetchKonsumen() async {
    final json = await _request(
      ApiConfig.adminKonsumenUrl,
      query: const {'action': 'list'},
    );
    final data = adminMap(json['data']) ?? json;
    final consumers = _firstList(data, const ['konsumen', 'customers', 'data']);
    final users = _firstList(data, const ['users_list', 'users', 'user_list']);
    return AdminKonsumenData(
      konsumen:
          (consumers.isEmpty && !identical(data, json)
                  ? _firstList(json, const ['konsumen', 'customers'])
                  : consumers)
              .map(AdminKonsumen.fromJson)
              .toList(),
      users:
          (users.isEmpty && !identical(data, json)
                  ? _firstList(json, const ['users_list', 'users', 'user_list'])
                  : users)
              .map(AdminUserOption.fromJson)
              .toList(),
    );
  }

  static Future<void> saveKonsumen({
    required AdminJson payload,
    required String action,
  }) async {
    await _request(
      ApiConfig.adminKonsumenUrl,
      method: 'POST',
      body: {'action': action, ...payload},
    );
  }

  static Future<void> deleteKonsumen(String id) async {
    await _request(
      ApiConfig.adminKonsumenUrl,
      method: 'POST',
      body: {'action': 'delete', 'id': id},
    );
  }

  static Future<List<AdminTransaksi>> fetchTransaksi() async {
    final json = await _request(
      ApiConfig.adminTransaksiUrl,
      query: const {'action': 'list'},
    );
    return _listFrom(json, const [
      'transaksi',
      'transactions',
      'data',
    ]).map(AdminTransaksi.fromJson).toList();
  }

  static Future<void> updateTransaksiStatus({
    required String idJual,
    required String status,
  }) async {
    await _request(
      ApiConfig.adminTransaksiUrl,
      method: 'POST',
      body: {'action': 'update_status', 'id_jual': idJual, 'status': status},
    );
  }

  static Future<int> deleteTransaksi({
    required String idJual,
    required bool restoreStock,
  }) async {
    final json = await _request(
      ApiConfig.adminTransaksiUrl,
      method: 'POST',
      body: {
        'action': 'delete',
        'id_jual': idJual,
        'restore_stock': restoreStock,
      },
    );
    final data = adminMap(json['data']);
    final rawCount = json['pending_count'] ?? data?['pending_count'];
    if (rawCount is num) return rawCount.toInt();
    if (rawCount is String) {
      final parsed = num.tryParse(rawCount.trim());
      if (parsed != null) return parsed.toInt();
    }
    throw Exception(
      'Transaksi berhasil dihapus, tetapi server tidak mengirim jumlah verifikasi terbaru.',
    );
  }

  static Future<AdminLaporanData> fetchLaporan({
    required bool global,
    String? tanggalAwal,
    String? tanggalAkhir,
    required String status,
  }) async {
    final query = <String, String>{
      'action': 'report',
      'mode': global ? 'global' : 'periodik',
      'status': _reportStatus(status),
      if (!global && tanggalAwal?.trim().isNotEmpty == true)
        'tgl_awal': tanggalAwal!.trim(),
      if (!global && tanggalAkhir?.trim().isNotEmpty == true)
        'tgl_akhir': tanggalAkhir!.trim(),
    };
    final json = await _request(ApiConfig.adminLaporanUrl, query: query);
    return AdminLaporanData.fromJson(json);
  }

  static String _reportStatus(String status) {
    switch (status.trim().toLowerCase()) {
      case 'lunas & selesai':
      case 'lunas_selesai':
        return 'lunas_selesai';
      case 'lunas':
        return 'Lunas';
      case 'selesai':
        return 'Selesai';
      case 'semua transaksi':
      case 'semua':
        return 'semua';
      case 'semua kecuali dibatalkan':
      case 'bukan_batal':
        return 'bukan_batal';
      default:
        return status;
    }
  }

  static Future<Map<String, dynamic>> _request(
    String endpoint, {
    String method = 'GET',
    Map<String, String>? query,
    AdminJson? body,
  }) async {
    final session = await _adminSession();
    final uri = Uri.parse(
      endpoint,
    ).replace(queryParameters: query == null || query.isEmpty ? null : query);
    final headers = _headers(session);
    if (method == 'POST') headers['Content-Type'] = 'application/json';

    final http.Response response;
    try {
      final Future<http.Response> request = method == 'POST'
          ? http.post(uri, headers: headers, body: jsonEncode(body ?? {}))
          : http.get(uri, headers: headers);
      response = await request.timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw Exception('Koneksi admin terlalu lama. Silakan coba kembali.');
    } on http.ClientException {
      throw Exception(
        'Tidak dapat terhubung ke server admin. Periksa server lokal.',
      );
    }
    return _validateResponse(response, 'permintaan Admin');
  }

  static Future<http.Response> _sendMultipart(
    http.MultipartRequest request,
    String operation,
  ) async {
    try {
      final streamed = await request.send().timeout(ApiConfig.timeout);
      return await http.Response.fromStream(streamed)
          .timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw Exception('$operation melewati batas waktu.');
    } on http.ClientException {
      throw Exception('Tidak dapat mengunggah produk ke server Admin.');
    }
  }

  static Map<String, dynamic> _validateResponse(
    http.Response response,
    String operation,
  ) {
    Map<String, dynamic>? json;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) json = Map<String, dynamic>.from(decoded);
    } on FormatException {
      json = null;
    }

    if (response.statusCode == 401) {
      throw Exception('Sesi Admin tidak valid. Silakan login kembali.');
    }
    if (response.statusCode == 403) {
      throw Exception('Akses ditolak. Akun Anda tidak memiliki izin Admin.');
    }
    if (response.statusCode >= 500) {
      final message = json?['message'];
      if (message is String && message.trim().isNotEmpty) {
        throw Exception(message);
      }
      throw Exception(
        'Server Admin sedang mengalami gangguan. Silakan coba lagi nanti.',
      );
    }
    if (json == null) {
      throw Exception('Respons server Admin tidak valid untuk $operation.');
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        json['status'] != 'ok') {
      final message = json['message'];
      if (message is String && message.trim().isNotEmpty) {
        throw Exception(message);
      }
      throw Exception('Permintaan Admin gagal. Silakan coba kembali.');
    }
    return json;
  }

  static Map<String, String> _headers(UserModel session) => {
    'X-Admin-Id': session.id.toString(),
  };

  static Future<UserModel> _adminSession() async {
    final session = await AuthService.getSession();
    if (session == null || session.id <= 0 || session.hakAkses != 1) {
      throw Exception('Sesi Admin tidak valid. Silakan login kembali.');
    }
    return session;
  }

  static List<AdminJson> _listFrom(AdminJson json, List<String> keys) {
    final data = adminMap(json['data']) ?? json;
    return _firstList(data, keys);
  }

  static List<AdminJson> _firstList(AdminJson json, List<String> keys) {
    for (final key in keys) {
      if (json[key] is List) return adminMaps(json[key]);
    }
    return const [];
  }
}
