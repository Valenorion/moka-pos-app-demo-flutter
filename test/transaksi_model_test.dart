import 'package:flutter_test/flutter_test.dart';
import 'package:uts_a112415676/models/transaksi_model.dart';

void main() {
  test('transaction models parse mixed numeric values and nullable fields', () {
    final city = CityOption.fromJson({
      'city_id': 39,
      'city_name': 'Bandung',
      'province_name': 'Jawa Barat',
    });
    final shipping = ShippingOption.fromJson({
      'courier': 'jne',
      'service': 'REG',
      'description': 'Regular',
      'cost': [
        {'value': '12000', 'etd': '2-3'},
      ],
    });
    final transaction = TransaksiModel.fromJson({
      'id_jual': 812,
      'tanggal': '2026-12-17',
      'user_id': '7',
      'subtotal': '50000',
      'pajak': 5000,
      'ongkir': '12000',
      'total_bayar': 67000.0,
      'bukti_bayar_url': null,
      'midtrans_order_id': 'MOKA-812',
      'snap_token': null,
      'payment_url': 'https://app.midtrans.com/snap/v2/vtweb/token',
      'transaction_status': 'pending',
      'payment_type': 'qris',
      'midtrans_transaction_id': 'TXN-812',
      'midtrans_channel': 'gopay',
      'midtrans_va_number': '1234567890',
      'midtrans_settlement_time': '2026-12-17 10:30:00',
      'items': [
        {'kd_brg': 'MKA-1', 'nm_brg': 'Latte', 'harga': '25000', 'qty': '2'},
      ],
    });

    expect(city.id, '39');
    expect(city.label, 'Bandung, Jawa Barat');
    expect(shipping.cost, 12000);
    expect(shipping.etd, '2-3');
    expect(transaction.idJual, '812');
    expect(transaction.userId, 7);
    expect(transaction.totalBayar, 67000);
    expect(transaction.buktiBayarUrl, isEmpty);
    expect(transaction.midtransOrderId, 'MOKA-812');
    expect(transaction.snapToken, isNull);
    expect(
      transaction.paymentUrl,
      'https://app.midtrans.com/snap/v2/vtweb/token',
    );
    expect(transaction.midtransStatus, 'pending');
    expect(transaction.midtransPaymentType, 'qris');
    expect(transaction.midtransTransactionId, 'TXN-812');
    expect(transaction.midtransChannel, 'gopay');
    expect(transaction.midtransVaNumber, '1234567890');
    expect(transaction.midtransSettlementTime, '2026-12-17 10:30:00');
    expect(transaction.items.single.subtotal, 50000);
  });

  test('transaction Midtrans metadata is safely nullable and copyable', () {
    final transaction = TransaksiModel.fromJson({
      'id_jual': 'MOKA-813',
      'midtrans_transaction_id': ' ',
      'midtrans_channel': null,
    });

    expect(transaction.midtransTransactionId, isNull);
    expect(transaction.midtransChannel, isNull);
    expect(transaction.midtransVaNumber, isNull);
    expect(
      transaction.copyWith(midtransVaNumber: '1234').midtransVaNumber,
      '1234',
    );
  });
}
