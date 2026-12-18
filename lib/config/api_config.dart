class ApiConfig {
  // Saat migrasi ke hosting, cukup ubah nilai baseUrl ini.
  static const String baseUrl = 'https://valenorion.my.id/moka_backend/api';
  static String get produkUrl => '$baseUrl/get_produk.php';
  static String get loginUrl => '$baseUrl/login.php';
  static String get googleLoginUrl => '$baseUrl/google_login.php';
  static String get registerUrl => '$baseUrl/register.php';
  static String get updateUserUrl => '$baseUrl/update_user.php';
  static String get ongkirUrl => '$baseUrl/ongkir.php';
  static String get checkoutUrl => '$baseUrl/checkout.php';
  static String get uploadBuktiUrl => '$baseUrl/upload_bukti.php';
  static String get historyUrl => '$baseUrl/get_history.php';
  static String get midtransCreateSnapUrl =>
      '$baseUrl/midtrans_create_snap.php';
  static String get midtransCheckStatusUrl =>
      '$baseUrl/midtrans_check_status.php';
  static String get adminDashboardUrl => '$baseUrl/admin_dashboard.php';
  static String get adminProdukUrl => '$baseUrl/admin_produk.php';
  static String get adminKonsumenUrl => '$baseUrl/admin_konsumen.php';
  static String get adminTransaksiUrl => '$baseUrl/admin_transaksi.php';
  static String get adminLaporanUrl => '$baseUrl/admin_laporan.php';
  static const Duration timeout = Duration(seconds: 15);
}
