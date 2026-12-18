import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uts_a112415676/theme/moka_motion.dart';

void main() {
  testWidgets('staggered content stays visible across ticker changes', (
    tester,
  ) async {
    var tickerEnabled = false;

    Widget buildPage({bool disableAnimations = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: TickerMode(
          enabled: tickerEnabled,
          child: const MokaStaggerItem(
            index: 0,
            playKey: 'history',
            child: Text('Riwayat transaksi'),
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildPage());
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);

    tickerEnabled = true;
    await tester.pumpWidget(buildPage());
    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);

    await tester.pumpWidget(buildPage(disableAnimations: true));
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
  });

  testWidgets('proof viewer supports double-tap zoom and close', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showMokaImageViewer(
                  context,
                  imageUrl: 'https://example.invalid/proof.jpg',
                ),
                child: const Text('Buka bukti'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka bukti'));
    await tester.pumpAndSettle();
    expect(find.text('Bukti pembayaran'), findsOneWidget);

    final image = find.byType(Image).last;
    await tester.tap(image);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(image);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Atur ulang zoom'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup gambar'));
    await tester.pumpAndSettle();
    expect(find.text('Bukti pembayaran'), findsNothing);
  });
}
