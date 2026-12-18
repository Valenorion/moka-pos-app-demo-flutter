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
    'deletes transaction with restore flag and reads pending count',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.headers['X-Admin-Id'], '7');
        expect(request.url.path, endsWith('/admin_transaksi.php'));
        expect(jsonDecode(request.body), {
          'action': 'delete',
          'id_jual': 'MOKA-123',
          'restore_stock': true,
        });
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': {'pending_count': '2'},
          }),
          200,
        );
      });

      final pendingCount = await http.runWithClient(
        () => AdminService.deleteTransaksi(
          idJual: 'MOKA-123',
          restoreStock: true,
        ),
        () => client,
      );

      expect(pendingCount, 2);
    },
  );
}
