import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_a112415676/admin/admin_shell_page.dart';

void main() {
  testWidgets('admin confirms delete, restores stock, and clears selection', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'isLoggedIn': true,
      'userDbId': 7,
      'userId': 'admin',
      'userHakAkses': 1,
    });

    Map<String, dynamic>? deleteBody;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('admin_dashboard.php')) {
        return http.Response(jsonEncode({'status': 'ok', 'data': {}}), 200);
      }
      if (path.endsWith('admin_produk.php')) {
        return http.Response(jsonEncode({'status': 'ok', 'data': []}), 200);
      }
      if (path.endsWith('admin_konsumen.php')) {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': {'konsumen': [], 'users': []},
          }),
          200,
        );
      }
      if (path.endsWith('admin_laporan.php')) {
        return http.Response(jsonEncode({'status': 'ok', 'data': {}}), 200);
      }
      if (path.endsWith('admin_transaksi.php') && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': [
              {
                'id_jual': 'MOKA-001',
                'tanggal': '2026-07-14',
                'status': 'Menunggu Pembayaran',
                'nama_pembeli': 'Ayu',
                'items': [],
              },
            ],
          }),
          200,
        );
      }
      if (path.endsWith('admin_transaksi.php') && request.method == 'POST') {
        deleteBody = Map<String, dynamic>.from(jsonDecode(request.body) as Map);
        return http.Response(
          jsonEncode({'status': 'ok', 'pending_count': 0}),
          200,
        );
      }
      return http.Response(
        jsonEncode({'status': 'error', 'message': 'Endpoint tidak dikenal'}),
        404,
      );
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: AdminShellPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transaksi').last);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(OutlinedButton, 'Hapus Transaksi'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Hapus Transaksi'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isTrue,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Hapus Transaksi'));
      await tester.pumpAndSettle();

      expect(deleteBody, {
        'action': 'delete',
        'id_jual': 'MOKA-001',
        'restore_stock': true,
      });
      expect(find.text('Belum ada transaksi.'), findsOneWidget);
      expect(find.text('MOKA-001'), findsNothing);
    }, () => client);
  });
}
