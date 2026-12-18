import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_a112415676/data/menu_data.dart';
import 'package:uts_a112415676/pages/checkout_page.dart';

void main() {
  testWidgets('Midtrans checkout hides manual and cash inputs at 360px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'isLoggedIn': true,
      'userDbId': 5,
      'userId': 'kasir',
      'userHakAkses': 2,
    });

    await tester.pumpWidget(
      MaterialApp(
        home: CheckoutPage(
          cart: [
            Product(
              1,
              'Moka Latte',
              '',
              25000,
              'Coffee',
              '',
              'assets/moka.png',
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Midtrans'));
    await tester.tap(find.text('Midtrans'));
    await tester.pumpAndSettle();

    expect(find.text('VA / QRIS / E-Wallet otomatis'), findsOneWidget);
    expect(
      find.textContaining('halaman resmi Midtrans setelah'),
      findsOneWidget,
    );
    expect(find.text('Bukti Pembayaran'), findsNothing);
    expect(find.text('Nominal uang diterima:'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
