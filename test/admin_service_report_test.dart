import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_a112415676/admin/services/admin_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'isLoggedIn': true,
      'userDbId': 7,
      'userId': 'admin',
      'userHakAkses': 1,
    });
  });

  test(
    'global report sends backend status and omits date parameters',
    () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['mode'], 'global');
        expect(request.url.queryParameters['status'], 'lunas_selesai');
        expect(request.url.queryParameters.containsKey('tgl_awal'), isFalse);
        expect(request.url.queryParameters.containsKey('tgl_akhir'), isFalse);
        return http.Response(jsonEncode({'status': 'ok', 'data': {}}), 200);
      });

      await http.runWithClient(
        () => AdminService.fetchLaporan(
          global: true,
          tanggalAwal: '',
          tanggalAkhir: '',
          status: 'Lunas & Selesai',
        ),
        () => client,
      );
    },
  );

  test('report status labels map to backend values', () async {
    const statuses = {
      'Lunas & Selesai': 'lunas_selesai',
      'Lunas': 'Lunas',
      'Selesai': 'Selesai',
      'Semua Transaksi': 'semua',
      'Semua kecuali Dibatalkan': 'bukan_batal',
    };

    for (final entry in statuses.entries) {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['mode'], 'periodik');
        expect(request.url.queryParameters['status'], entry.value);
        expect(request.url.queryParameters['tgl_awal'], '2026-12-01');
        expect(request.url.queryParameters['tgl_akhir'], '2026-12-17');
        return http.Response(jsonEncode({'status': 'ok', 'data': {}}), 200);
      });

      await http.runWithClient(
        () => AdminService.fetchLaporan(
          global: false,
          tanggalAwal: '2026-12-01',
          tanggalAkhir: '2026-12-17',
          status: entry.key,
        ),
        () => client,
      );
    }
  });
}
