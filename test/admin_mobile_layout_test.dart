import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_a112415676/admin/admin_shell_page.dart';

void main() {
  testWidgets('admin shell renders without overflow at 360 logical pixels', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'isLoggedIn': true,
      'userDbId': 1,
      'userId': 'admin',
      'userName': 'Administrator',
      'userHakAkses': 1,
    });

    final client = MockClient((request) async {
      expect(
        request.headers.entries.any(
          (entry) =>
              entry.key.toLowerCase() == 'x-admin-id' && entry.value == '1',
        ),
        isTrue,
        reason: 'Admin API requests must include the authenticated admin ID.',
      );
      final path = request.url.path;
      final Object data;
      if (path.endsWith('admin_dashboard.php')) {
        data = {
          'total_produk': 0,
          'stok_menipis': 0,
          'total_konsumen': 0,
          'total_transaksi': 0,
          'menunggu_verifikasi': 0,
          'total_omzet': 0,
          'transaksi_terbaru': [],
        };
      } else if (path.endsWith('admin_konsumen.php')) {
        data = {'konsumen': [], 'users_list': []};
      } else if (path.endsWith('admin_laporan.php')) {
        data = {
          'jumlah_transaksi': 0,
          'subtotal': 0,
          'pajak': 0,
          'ongkir': 0,
          'grand_total': 0,
          'transaksi': [],
        };
      } else {
        data = [];
      }

      return http.Response(
        jsonEncode({'status': 'ok', 'data': data}),
        200,
        headers: const {'content-type': 'application/json'},
      );
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: AdminShellPage()));
      await tester.pumpAndSettle();
    }, () => client);

    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.byTooltip('Profil admin'), findsOneWidget);
    await tester.tap(find.byTooltip('Profil admin'));
    await tester.pumpAndSettle();
    expect(find.text('Info Akun'), findsOneWidget);
    expect(find.text('Refresh Data'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
    await tester.tap(find.text('Info Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Role'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();

    for (final tab in ['Produk', 'Konsumen', 'Transaksi', 'Laporan']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Profil admin'), findsOneWidget);
      for (final width in [360.0, 444.0, 768.0, 1440.0]) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$tab at $width px');
        expect(
          tester.getRect(find.byTooltip('Profil admin')).right,
          closeTo(width - 18, 1),
          reason:
              '$tab profile button should align with card inset at $width px',
        );
      }
    }

    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Produk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Produk'));
    await tester.pumpAndSettle();
    expect(find.text('Foto Produk'), findsOneWidget);
    expect(find.text('Pilih dari Galeri'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -900));
    await tester.pumpAndSettle();
    final advancedOptions = find.text('Opsi lanjutan (path asset bawaan)');
    expect(find.text('Opsi lanjutan (path asset bawaan)'), findsOneWidget);
    expect(find.text('Path gambar assets/ (opsional)'), findsNothing);
    await tester.tap(advancedOptions);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Path gambar assets/ (opsional)'), findsOneWidget);

    final layoutError = tester.takeException();
    expect(layoutError, isNull);
  });
}
