import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uts_a112415676/widgets/midtrans_receipt_card.dart';

void main() {
  testWidgets(
    'shows Midtrans receipt details and hides empty optional fields',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MidtransReceiptCard(
              orderId: 'MOKA-100',
              transactionId: 'TXN-100',
              status: 'settlement',
              paymentType: 'bank_transfer',
              channel: 'bca',
              vaNumber: '1234567890',
              totalBayar: 125000,
              settlementTime: '',
            ),
          ),
        ),
      );

      expect(find.text('Terverifikasi Otomatis · Midtrans'), findsOneWidget);
      expect(find.text('MOKA-100'), findsOneWidget);
      expect(find.text('TXN-100'), findsOneWidget);
      expect(find.text('bank_transfer · bca'), findsOneWidget);
      expect(find.text('1234567890'), findsOneWidget);
      expect(find.text('Rp 125.000'), findsOneWidget);
      expect(find.text('Waktu Lunas'), findsNothing);
    },
  );

  testWidgets('shows the pending-payment badge', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MidtransReceiptCard(
            orderId: 'MOKA-101',
            transactionId: null,
            status: 'pending',
            paymentType: 'qris',
            channel: null,
            vaNumber: null,
            totalBayar: 50000,
            settlementTime: null,
          ),
        ),
      ),
    );

    expect(find.text('Menunggu Pembayaran'), findsOneWidget);
    expect(find.text('Nomor VA / Kode Bayar'), findsNothing);
    expect(find.text('Transaction ID'), findsNothing);
  });
}
