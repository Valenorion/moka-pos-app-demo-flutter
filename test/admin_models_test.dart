import 'package:flutter_test/flutter_test.dart';
import 'package:uts_a112415676/admin/models/admin_models.dart';

void main() {
  test('admin product parses API values and image fallback', () {
    final product = AdminProduk.fromJson({
      'id': 8,
      'kd_brg': 'PRD-08',
      'nm_brg': 'Moka Latte',
      'gambar_url': '',
      'gambar': 'assets/moka.png',
      'harga': '25000.5',
      'stok': '4',
      'stok_min': '10',
      'berat': 300,
    });

    expect(product.id, '8');
    expect(product.kdBrg, 'PRD-08');
    expect(product.harga, 25000.5);
    expect(product.stok, 4);
    expect(product.gambar, 'assets/moka.png');

    final uploadedProduct = AdminProduk.fromJson({
      'gambar_url': 'https://localhost/uploads/produk/moka.jpg',
      'gambar': 'legacy.jpg',
    });
    expect(uploadedProduct.gambar, 'https://localhost/uploads/produk/moka.jpg');
  });

  test('dashboard parses counters and recent transactions', () {
    final dashboard = AdminDashboardData.fromJson({
      'status': 'ok',
      'data': {
        'total_produk': '12',
        'stok_menipis': 3,
        'total_konsumen': '9',
        'total_transaksi': 24,
        'menunggu_verifikasi': '2',
        'total_omzet': '1250000',
        'transaksi_terbaru': [
          {
            'id_jual': 'MOKA-100',
            'status': 'Menunggu Verifikasi',
            'items': [
              {'nm_brg': 'Moka Latte', 'qty': '2', 'harga': '25000'},
            ],
          },
        ],
      },
    });

    expect(dashboard.totalProduk, 12);
    expect(dashboard.menungguVerifikasi, 2);
    expect(dashboard.totalOmzet, 1250000);
    expect(dashboard.transaksiTerbaru.single.idJual, 'MOKA-100');
    expect(dashboard.transaksiTerbaru.single.items.single.subtotal, 50000);
  });

  test('dashboard reads nested KPI values and recent rows', () {
    final dashboard = AdminDashboardData.fromJson({
      'status': 'ok',
      'data': {
        'kpi': {
          'total_produk': '18',
          'stok_menipis': 3.0,
          'total_konsumen': '11',
          'total_transaksi': 27,
          'menunggu_verifikasi': '4',
          'total_omzet': '1250500.5',
        },
        'recent_transactions': [
          {'id_jual': 'MOKA-101', 'status': 'Lunas'},
        ],
      },
    });

    expect(dashboard.totalProduk, 18);
    expect(dashboard.stokMenipis, 3);
    expect(dashboard.konsumen, 11);
    expect(dashboard.transaksi, 27);
    expect(dashboard.menungguVerifikasi, 4);
    expect(dashboard.totalOmzet, 1250500.5);
    expect(dashboard.transaksiTerbaru.single.idJual, 'MOKA-101');
  });

  test('report reads nested summary values and rows', () {
    final report = AdminLaporanData.fromJson({
      'status': 'ok',
      'data': {
        'summary': {
          'jumlah_transaksi': '5',
          'total_subtotal': 500000.0,
          'total_pajak': '50000',
          'total_ongkir': 25000,
          'grand_total': '575000',
        },
        'rows': [
          {
            'id_jual': 'MOKA-102',
            'tanggal': '2026-12-17',
            'status': 'Selesai',
            'total_bayar': '115000',
          },
        ],
      },
    });

    expect(report.jumlahTransaksi, 5);
    expect(report.subtotal, 500000);
    expect(report.pajak, 50000);
    expect(report.ongkir, 25000);
    expect(report.grandTotal, 575000);
    expect(report.transaksi.single.idJual, 'MOKA-102');
  });

  test('admin transaction parses Midtrans status and channel', () {
    final transaction = AdminTransaksi.fromJson({
      'id_jual': 'MOKA-103',
      'metode_bayar': 'Midtrans',
      'midtrans_status': 'settlement',
      'payment_type': 'bank_transfer',
      'midtrans_order_id': 'MOKA-103',
      'midtrans_transaction_id': 'TXN-103',
      'midtrans_channel': 'bca',
      'midtrans_va_number': '12345678',
      'midtrans_settlement_time': '2026-12-17 12:00:00',
    });

    expect(transaction.midtransStatus, 'settlement');
    expect(transaction.midtransPaymentType, 'bank_transfer');
    expect(transaction.midtransOrderId, 'MOKA-103');
    expect(transaction.midtransTransactionId, 'TXN-103');
    expect(transaction.midtransChannel, 'bca');
    expect(transaction.midtransVaNumber, '12345678');
    expect(transaction.midtransSettlementTime, '2026-12-17 12:00:00');
  });
}
