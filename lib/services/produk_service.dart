import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../data/menu_data.dart';

class ProdukService {
  static Future<List<Product>> fetchProduk({
    String? category,
    String? query,
  }) async {
    final queryParameters = <String, String>{};
    if (category != null && category.trim().isNotEmpty) {
      queryParameters['category'] = category.trim();
    }
    if (query != null && query.trim().isNotEmpty) {
      queryParameters['query'] = query.trim();
    }
    final uri = Uri.parse(ApiConfig.produkUrl).replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );

    final http.Response response;
    try {
      response = await http.get(uri).timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw Exception('Koneksi ke server terlalu lama. Silakan coba lagi.');
    } on http.ClientException {
      throw Exception(
        'Tidak dapat terhubung ke server produk. Periksa koneksi dan server lokal.',
      );
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Server produk mengembalikan status HTTP ${response.statusCode}.',
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw Exception('Respons server produk bukan JSON yang valid.');
    }

    if (decoded is! Map) {
      throw Exception('Format respons server produk tidak sesuai.');
    }
    final json = Map<String, dynamic>.from(decoded);
    if (json['status'] != 'ok') {
      throw Exception(
        'Server produk tidak mengirim status berhasil (status harus "ok").',
      );
    }
    final data = json['data'];
    if (data is! List) {
      throw Exception('Data produk dari server tidak berbentuk daftar.');
    }

    return data.map((item) {
      if (item is! Map) {
        throw Exception(
          'Salah satu data produk memiliki format yang tidak sesuai.',
        );
      }
      return Product.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }
}
