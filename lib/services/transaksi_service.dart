import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../config/api_config.dart';
import '../models/transaksi_model.dart';

class CitySearchResult {
  final List<CityOption> cities;
  final bool isMock;

  const CitySearchResult({required this.cities, required this.isMock});
}

class ShippingCostsResult {
  final List<ShippingOption> options;
  final bool isMock;

  const ShippingCostsResult({required this.options, required this.isMock});
}

class TransaksiService {
  static Future<CitySearchResult> searchCity(String query) async {
    final uri = Uri.parse(ApiConfig.ongkirUrl)
        .replace(queryParameters: {'action': 'search_city', 'q': query.trim()});
    final json = await _requestJson(
      () => http.get(uri),
      operation: 'pencarian kota',
    );
    final data = _listData(json, const ['cities', 'results', 'data']);
    return CitySearchResult(
      cities: data
          .whereType<Map>()
          .map((item) => CityOption.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      isMock: _isMock(json),
    );
  }

  static Future<ShippingCostsResult> getShippingCosts({
    required String destinationId,
    required int weight,
    required String courier,
  }) async {
    final uri = Uri.parse(ApiConfig.ongkirUrl)
        .replace(queryParameters: const {'action': 'cost'});
    final json = await _requestJson(
      () => http.post(
        uri,
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'destination_id': destinationId,
          'weight': weight,
          'courier': courier,
        }),
      ),
      operation: 'pemeriksaan ongkir',
    );
    final data = _listData(json, const ['costs', 'options', 'results', 'data']);
    final options = <ShippingOption>[];
    for (final item in data.whereType<Map>()) {
      final entry = Map<String, dynamic>.from(item);
      final nestedCosts = entry['costs'];
      if (nestedCosts is List) {
        for (final nestedCost in nestedCosts.whereType<Map>()) {
          options.add(
            ShippingOption.fromJson({
              'courier': entry['courier'] ?? entry['code'] ?? courier,
              ...Map<String, dynamic>.from(nestedCost),
            }),
          );
        }
      } else {
        options.add(
          ShippingOption.fromJson({
            'courier': entry['courier'] ?? courier,
            ...entry,
          }),
        );
      }
    }
    return ShippingCostsResult(options: options, isMock: _isMock(json));
  }

  static Future<TransaksiModel> checkout({
    required int userId,
    int? konsumenId,
    required String namaPembeli,
    required String alamatTujuan,
    required String kotaTujuan,
    required String destinationId,
    required String kurir,
    required String paketOngkir,
    required int totalBerat,
    required double subtotal,
    required double pajak,
    required double ongkir,
    required double totalBayar,
    required String metodeBayar,
    required double jumlahBayar,
    required double kembalian,
    required List<TransaksiItem> items,
  }) async {
    final body = <String, dynamic>{
      'user_id': userId,
      'nama_pembeli': namaPembeli,
      'alamat_tujuan': alamatTujuan,
      'kota_tujuan': kotaTujuan,
      'destination_id': destinationId,
      'kurir': kurir,
      'paket_ongkir': paketOngkir,
      'total_berat': totalBerat,
      'subtotal': subtotal,
      'pajak': pajak,
      'ongkir': ongkir,
      'total_bayar': totalBayar,
      'metode_bayar': metodeBayar,
      'jumlah_bayar': jumlahBayar,
      'kembalian': kembalian,
      'items': items.map((item) => item.toJson()).toList(),
    };
    if (konsumenId != null) body['konsumen_id'] = konsumenId;
    final json = await _requestJson(
      () => http.post(
        Uri.parse(ApiConfig.checkoutUrl),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ),
      operation: 'checkout',
    );
    final responseData = _transactionData(json);
    final transaction = TransaksiModel.fromJson({...body, ...responseData});
    if (transaction.idJual.isEmpty) {
      throw Exception('Server tidak mengembalikan ID transaksi.');
    }
    return transaction;
  }

  static Future<Map<String, dynamic>> createMidtransSnap({
    required String idJual,
    bool forceNew = false,
  }) async {
    final json = await _requestJson(
      () => http.post(
        Uri.parse(ApiConfig.midtransCreateSnapUrl),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'id_jual': idJual, 'force_new': forceNew}),
      ),
      operation: 'pembuatan pembayaran Midtrans',
    );
    final data = _midtransData(json);
    final paymentUrl = _firstText(data, const [
      'payment_url',
      'redirect_url',
      'paymentUrl',
      'redirectUrl',
    ]);
    if (paymentUrl.isEmpty) {
      throw Exception(
        'Server tidak mengirim link pembayaran Midtrans. '
        'Transaksi tetap tersimpan di Pesanan.',
      );
    }
    return {
      'midtransOrderId': _firstText(data, const [
        'midtrans_order_id',
        'order_id',
        'midtransOrderId',
      ]),
      'snapToken': _firstText(data, const ['snap_token', 'token', 'snapToken']),
      'paymentUrl': paymentUrl,
      'midtransStatus': _firstText(data, const [
        'midtrans_status',
        'transaction_status',
        'midtransStatus',
      ]),
      'message': _midtransMessage(json, data),
    };
  }

  static Future<Map<String, dynamic>> checkMidtransStatus({
    required String idJual,
  }) async {
    final json = await _requestJson(
      () => http.post(
        Uri.parse(ApiConfig.midtransCheckStatusUrl),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'id_jual': idJual}),
      ),
      operation: 'pemeriksaan status pembayaran Midtrans',
    );
    final data = _midtransData(json);
    final status = _firstText(data, const [
      'midtrans_status',
      'transaction_status',
      'payment_status',
      'midtransStatus',
      'status',
    ]);
    if (status.isEmpty || status.toLowerCase() == 'ok') {
      throw Exception(
        'Server tidak mengirim status terbaru pembayaran Midtrans.',
      );
    }
    return {
      'status': status,
      'midtransStatus': status,
      'midtransPaymentType': _firstText(data, const [
        'midtrans_payment_type',
        'payment_type',
        'midtransPaymentType',
      ]),
      'midtransOrderId': _firstText(data, const [
        'midtrans_order_id',
        'order_id',
        'midtransOrderId',
      ]),
      'midtransTransactionId': _firstText(data, const [
        'midtrans_transaction_id',
        'midtransTransactionId',
      ]),
      'midtransChannel': _firstText(data, const [
        'midtrans_channel',
        'midtransChannel',
      ]),
      'midtransVaNumber': _firstText(data, const [
        'midtrans_va_number',
        'midtransVaNumber',
      ]),
      'midtransSettlementTime': _firstText(data, const [
        'midtrans_settlement_time',
        'midtransSettlementTime',
      ]),
      'message': _midtransMessage(
        json,
        data,
        fallback: 'Status pembayaran terbaru: $status.',
      ),
    };
  }

  static Future<void> uploadBuktiBayar({
    required String idJual,
    required XFile file,
  }) async {
    final bytes = await file.readAsBytes();
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(ApiConfig.uploadBuktiUrl),
    )..fields['id_jual'] = idJual;
    request.files.add(
      http.MultipartFile.fromBytes('bukti_bayar', bytes, filename: file.name),
    );

    final http.Response response;
    try {
      final streamedResponse = await request.send().timeout(ApiConfig.timeout);
      response = await http.Response.fromStream(streamedResponse)
          .timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw Exception('Upload bukti bayar melewati batas waktu.');
    } on http.ClientException {
      throw Exception(
        'Tidak dapat mengunggah bukti bayar. Periksa koneksi server lokal.',
      );
    }
    _parseResponse(response, operation: 'upload bukti bayar');
  }

  static Future<List<TransaksiModel>> fetchHistory({
    int? userId,
    String? idJual,
  }) async {
    final queryParameters = <String, String>{};
    if (userId != null) queryParameters['user_id'] = userId.toString();
    if (idJual != null && idJual.trim().isNotEmpty) {
      queryParameters['id_jual'] = idJual.trim();
    }
    final uri = Uri.parse(ApiConfig.historyUrl).replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final json = await _requestJson(
      () => http.get(uri),
      operation: 'riwayat transaksi',
    );
    return _listData(json, const ['transactions', 'history', 'data'])
        .whereType<Map>()
        .map((item) => TransaksiModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<Map<String, dynamic>> _requestJson(
    Future<http.Response> Function() request, {
    required String operation,
  }) async {
    final http.Response response;
    try {
      response = await request().timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw Exception('Permintaan $operation melewati batas waktu.');
    } on http.ClientException {
      throw Exception(
        'Tidak dapat terhubung untuk $operation. Periksa server lokal.',
      );
    }
    return _parseResponse(response, operation: operation);
  }

  static Map<String, dynamic> _parseResponse(
    http.Response response, {
    required String operation,
  }) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'Server gagal memproses $operation '
          '(HTTP ${response.statusCode}).',
        );
      }
      throw Exception('Respons $operation dari server bukan JSON yang valid.');
    }
    if (decoded is! Map) {
      throw Exception('Format respons $operation dari server tidak sesuai.');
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
        'Permintaan $operation gagal (HTTP ${response.statusCode}).',
      );
    }
    return json;
  }

  static List<dynamic> _listData(Map<String, dynamic> json, List<String> keys) {
    dynamic data = json['data'];
    if (data is Map) {
      for (final key in keys) {
        if (data[key] is List) {
          data = data[key];
          break;
        }
      }
    }
    if (data is! List) {
      for (final key in keys) {
        if (json[key] is List) {
          data = json[key];
          break;
        }
      }
    }
    return data is List ? data : const [];
  }

  static Map<String, dynamic> _transactionData(Map<String, dynamic> json) {
    dynamic data = json['data'] ?? json['transaksi'] ?? json;
    if (data is Map && data['transaksi'] is Map) {
      data = data['transaksi'];
    }
    if (data is! Map) {
      throw Exception('Data transaksi dari server tidak sesuai.');
    }
    return Map<String, dynamic>.from(data);
  }

  static Map<String, dynamic> _midtransData(Map<String, dynamic> json) {
    final rawData = json['data'] ?? json['result'] ?? json;
    if (rawData is! Map) {
      throw Exception('Data pembayaran Midtrans dari server tidak sesuai.');
    }
    final data = Map<String, dynamic>.from(rawData);
    for (final key in const ['payment', 'transaction', 'snap']) {
      final nested = data[key];
      if (nested is Map) {
        return {...data, ...Map<String, dynamic>.from(nested)};
      }
    }
    return data;
  }

  static String _firstText(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return '';
  }

  static String _midtransMessage(
    Map<String, dynamic> json,
    Map<String, dynamic> data, {
    String fallback = 'Pembayaran Midtrans berhasil diproses.',
  }) {
    final message = _firstText(data, const ['message', 'pesan']);
    if (message.isNotEmpty) return message;
    final rootMessage = _firstText(json, const ['message', 'pesan']);
    return rootMessage.isNotEmpty ? rootMessage : fallback;
  }

  static bool _isMock(Map<String, dynamic> json) {
    final data = json['data'];
    final value =
        json['isMock'] ??
        json['is_mock'] ??
        (data is Map ? data['isMock'] ?? data['is_mock'] : null);
    if (value is bool) return value;
    if (value is num) return value != 0;
    return value?.toString().toLowerCase() == 'true' ||
        value?.toString() == '1';
  }
}
