import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:uts_a112415676/services/transaksi_service.dart';

void main() {
  test('creates Snap payment with transaction id and forceNew flag', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, endsWith('/midtrans_create_snap.php'));
      expect(jsonDecode(request.body), {
        'id_jual': 'MOKA-201',
        'force_new': true,
      });
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'data': {
            'order_id': 'MOKA-201',
            'token': 'snap-token',
            'redirect_url': 'https://app.midtrans.com/snap/v2/vtweb/snap-token',
          },
        }),
        200,
      );
    });

    final result = await http.runWithClient(
      () => TransaksiService.createMidtransSnap(
        idJual: 'MOKA-201',
        forceNew: true,
      ),
      () => client,
    );

    expect(result['midtransOrderId'], 'MOKA-201');
    expect(result['snapToken'], 'snap-token');
    expect(
      result['paymentUrl'],
      'https://app.midtrans.com/snap/v2/vtweb/snap-token',
    );
  });

  test('checks Midtrans status and returns server message', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, endsWith('/midtrans_check_status.php'));
      expect(jsonDecode(request.body), {'id_jual': 'MOKA-202'});
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'message': 'Pembayaran berhasil diverifikasi.',
          'data': {
            'transaction_status': 'settlement',
            'payment_type': 'qris',
            'midtrans_transaction_id': 'TXN-202',
            'midtrans_channel': 'gopay',
            'midtrans_va_number': '123456789',
            'midtrans_settlement_time': '2026-12-17 12:00:00',
          },
        }),
        200,
      );
    });

    final result = await http.runWithClient(
      () => TransaksiService.checkMidtransStatus(idJual: 'MOKA-202'),
      () => client,
    );

    expect(result['status'], 'settlement');
    expect(result['midtransPaymentType'], 'qris');
    expect(result['midtransTransactionId'], 'TXN-202');
    expect(result['midtransChannel'], 'gopay');
    expect(result['midtransVaNumber'], '123456789');
    expect(result['midtransSettlementTime'], '2026-12-17 12:00:00');
    expect(result['message'], 'Pembayaran berhasil diverifikasi.');
  });
}
