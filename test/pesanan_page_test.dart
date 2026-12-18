import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_a112415676/main.dart';
import 'package:uts_a112415676/pages/pesanan_page.dart';
import 'package:uts_a112415676/theme/moka_motion.dart';

void main() {
  testWidgets(
    'history renders, proof opens from card and receipt, mouse pull refreshes',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({
        'isLoggedIn': true,
        'userDbId': 5,
        'userId': 'kasir',
        'userHakAkses': 2,
      });

      var historyRequests = 0;
      final client = MockClient((request) async {
        expect(request.url.path, endsWith('/get_history.php'));
        expect(request.url.queryParameters['user_id'], '5');
        historyRequests++;
        final transactions = historyRequests == 1
            ? [
                {
                  'id_jual': 'MOKA-HISTORY-01',
                  'tanggal': '2026-12-17',
                  'nama_pembeli': 'Ayu',
                  'metode_bayar': 'QRIS',
                  'status': 'Menunggu Verifikasi',
                  'bukti_bayar_url': 'https://example.invalid/bukti-bayar.jpg',
                  'total_bayar': 25000,
                },
              ]
            : <Map<String, dynamic>>[];
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'data': {'transactions': transactions},
          }),
          200,
          headers: const {'content-type': 'application/json'},
        );
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(
          const MaterialApp(
            scrollBehavior: MokaScrollBehavior(),
            home: PesananPage(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('MOKA-HISTORY-01'), findsOneWidget);
        expect(find.byType(ListView), findsOneWidget);
        expect(
          tester.widget<ListView>(find.byType(ListView)).physics,
          isA<AlwaysScrollableScrollPhysics>(),
        );
        final staggerOpacity = tester.widget<Opacity>(
          find.descendant(
            of: find.byType(MokaStaggerItem),
            matching: find.byType(Opacity),
          ),
        );
        expect(staggerOpacity.opacity, 1);

        final cardProof = find.byIcon(Icons.zoom_in).first;
        await tester.ensureVisible(cardProof);
        await tester.pumpAndSettle();
        await tester.tap(cardProof);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Tutup gambar'), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup gambar'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('MOKA-HISTORY-01'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('MOKA-HISTORY-01'));
        await tester.pumpAndSettle();
        final receiptProof = find.descendant(
          of: find.byType(Dialog),
          matching: find.byIcon(Icons.zoom_in),
        );
        await tester.ensureVisible(receiptProof);
        await tester.pumpAndSettle();
        await tester.tap(receiptProof);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Tutup gambar'), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup gambar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tutup Struk'));
        await tester.pumpAndSettle();

        final listFinder = find.byType(ListView);
        final scrollableState = tester.state<ScrollableState>(
          find
              .descendant(of: listFinder, matching: find.byType(Scrollable))
              .first,
        );
        scrollableState.position.jumpTo(0);
        await tester.pump();
        final mouse = await tester.startGesture(
          tester.getCenter(listFinder),
          kind: PointerDeviceKind.mouse,
        );
        await mouse.moveBy(const Offset(0, 320));
        await tester.pump();
        await mouse.up();
        await tester.pumpAndSettle();

        expect(historyRequests, 2);
        expect(find.text('Belum ada transaksi tersimpan.'), findsOneWidget);
      }, () => client);

      final dragDevices = const MokaScrollBehavior().dragDevices;
      expect(dragDevices, contains(PointerDeviceKind.touch));
      expect(dragDevices, contains(PointerDeviceKind.mouse));
      expect(dragDevices, contains(PointerDeviceKind.trackpad));
      expect(dragDevices, contains(PointerDeviceKind.stylus));
    },
  );

  testWidgets('pending Midtrans order offers automatic payment actions only', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'isLoggedIn': true,
      'userDbId': 5,
      'userId': 'kasir',
      'userHakAkses': 2,
    });

    var historyRequests = 0;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/midtrans_check_status.php')) {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'message': 'Pembayaran berhasil diverifikasi.',
            'data': {'transaction_status': 'settlement'},
          }),
          200,
          headers: const {'content-type': 'application/json'},
        );
      }
      expect(request.url.path, endsWith('/get_history.php'));
      historyRequests++;
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'data': {
            'transactions': [
              {
                'id_jual': 'MOKA-MIDTRANS-01',
                'metode_bayar': 'Midtrans',
                'status': historyRequests == 1
                    ? 'Menunggu Pembayaran'
                    : 'Lunas',
                'payment_url': 'https://app.midtrans.com/snap/payment',
                'transaction_status': historyRequests == 1
                    ? 'pending'
                    : 'settlement',
                'total_bayar': '25000',
              },
            ],
          },
        }),
        200,
        headers: const {'content-type': 'application/json'},
      );
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: PesananPage())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bayar Sekarang'), findsOneWidget);
      expect(find.text('Cek Status'), findsOneWidget);
      expect(find.text('Upload Bukti Bayar'), findsNothing);
      await tester.ensureVisible(find.text('Cek Status'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cek Status'));
      await tester.pumpAndSettle();
      expect(find.text('Pembayaran berhasil diverifikasi.'), findsOneWidget);
      expect(find.text('Lunas'), findsOneWidget);
      expect(find.text('Bayar Sekarang'), findsNothing);
      expect(find.text('Cek Status'), findsNothing);
      expect(historyRequests, 2);
    }, () => client);
  });
}
