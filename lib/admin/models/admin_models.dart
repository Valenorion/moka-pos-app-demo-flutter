typedef AdminJson = Map<String, dynamic>;

String adminText(Object? value, {String fallback = ''}) =>
    value == null ? fallback : value.toString();

String? _adminNullableText(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

num adminNumber(Object? value) {
  if (value is num) return value;
  return num.tryParse(value?.toString().trim() ?? '') ?? 0;
}

int adminInt(Object? value) => adminNumber(value).toInt();

AdminJson? adminMap(Object? value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

List<AdminJson> adminSources(AdminJson json) {
  final data = adminMap(json['data']);
  final dataKpi = adminMap(data?['kpi']);
  final rootKpi = adminMap(json['kpi']);
  final dataSummary = adminMap(data?['summary']);
  final rootSummary = adminMap(json['summary']);
  return [?dataKpi, ?rootKpi, ?dataSummary, ?rootSummary, ?data, json];
}

Object? adminValue(List<AdminJson> sources, List<String> keys) {
  for (final source in sources) {
    for (final key in keys) {
      final value = source[key];
      if (value != null) return value;
    }
  }
  return null;
}

List<AdminJson> adminMaps(Object? value) {
  if (value is! List) return const [];
  return value.whereType<Map>().map(Map<String, dynamic>.from).toList();
}

class AdminDashboardData {
  final int totalProduk;
  final int stokMenipis;
  final int konsumen;
  final int transaksi;
  final int menungguVerifikasi;
  final num totalOmzet;
  final List<AdminTransaksi> transaksiTerbaru;

  const AdminDashboardData({
    required this.totalProduk,
    required this.stokMenipis,
    required this.konsumen,
    required this.transaksi,
    required this.menungguVerifikasi,
    required this.totalOmzet,
    required this.transaksiTerbaru,
  });

  factory AdminDashboardData.fromJson(AdminJson json) {
    final sources = adminSources(json);
    final latest = adminValue(sources, const [
      'transaksi_terbaru',
      'recent_transactions',
      'latest_transactions',
      'transaksiTerbaru',
      'recent',
      'rows',
    ]);
    return AdminDashboardData(
      totalProduk: adminInt(
        adminValue(sources, const [
          'total_produk',
          'totalProduk',
          'produk_total',
          'total_products',
        ]),
      ),
      stokMenipis: adminInt(
        adminValue(sources, const [
          'stok_menipis',
          'stokMenipis',
          'produk_menipis',
          'low_stock',
        ]),
      ),
      konsumen: adminInt(
        adminValue(sources, const [
          'total_konsumen',
          'konsumen',
          'total_customers',
        ]),
      ),
      transaksi: adminInt(
        adminValue(sources, const [
          'total_transaksi',
          'transaksi',
          'jumlah_transaksi',
        ]),
      ),
      menungguVerifikasi: adminInt(
        adminValue(sources, const [
          'menunggu_verifikasi',
          'menungguVerifikasi',
          'pending_verification',
        ]),
      ),
      totalOmzet: adminNumber(
        adminValue(sources, const [
          'total_omzet',
          'omzet',
          'totalOmzet',
          'grand_total',
        ]),
      ),
      transaksiTerbaru: adminMaps(latest).map(AdminTransaksi.fromJson).toList(),
    );
  }
}

class AdminProduk {
  final String id;
  final String kdBrg;
  final String nmBrg;
  final String detail;
  final String satuan;
  final String category;
  final String tag;
  final String gambar;
  final num harga;
  final num hargaBeli;
  final int stok;
  final int stokMin;
  final int berat;

  const AdminProduk({
    required this.id,
    required this.kdBrg,
    required this.nmBrg,
    required this.detail,
    required this.satuan,
    required this.category,
    required this.tag,
    required this.gambar,
    required this.harga,
    required this.hargaBeli,
    required this.stok,
    required this.stokMin,
    required this.berat,
  });

  factory AdminProduk.fromJson(AdminJson json) {
    final imageUrl = adminText(json['gambar_url']);
    return AdminProduk(
      id: adminText(json['id'] ?? json['id_brg'] ?? json['kd_brg']),
      kdBrg: adminText(json['kd_brg'] ?? json['kdBrg']),
      nmBrg: adminText(json['nm_brg'] ?? json['name'] ?? json['nmBrg']),
      detail: adminText(json['detail']),
      satuan: adminText(json['satuan'], fallback: 'Cup'),
      category: adminText(json['category'] ?? json['kategori']),
      tag: adminText(json['tag']),
      gambar: imageUrl.isNotEmpty
          ? imageUrl
          : adminText(json['gambar'] ?? json['image']),
      harga: adminNumber(json['harga'] ?? json['price']),
      hargaBeli: adminNumber(json['harga_beli'] ?? json['hargaBeli']),
      stok: adminInt(json['stok']),
      stokMin: adminInt(json['stok_min'] ?? json['stokMin']),
      berat: adminInt(json['berat']),
    );
  }
}

class AdminKonsumen {
  final String id;
  final String userId;
  final String username;
  final String nama;
  final String email;
  final String noHp;
  final String kotaNama;
  final String kotaId;
  final String alamat;

  const AdminKonsumen({
    required this.id,
    required this.userId,
    required this.username,
    required this.nama,
    required this.email,
    required this.noHp,
    required this.kotaNama,
    required this.kotaId,
    required this.alamat,
  });

  factory AdminKonsumen.fromJson(AdminJson json) => AdminKonsumen(
    id: adminText(json['id'] ?? json['konsumen_id']),
    userId: adminText(json['user_id'] ?? json['userId']),
    username: adminText(json['username'] ?? json['user_name']),
    nama: adminText(json['nama'] ?? json['nama_konsumen'] ?? json['name']),
    email: adminText(json['email']),
    noHp: adminText(
      json['no_hp'] ?? json['no_telp'] ?? json['noHp'] ?? json['telepon'],
    ),
    kotaNama: adminText(json['kota_nama'] ?? json['kotaNama'] ?? json['kota']),
    kotaId: adminText(json['kota_id'] ?? json['kotaId']),
    alamat: adminText(json['alamat']),
  );
}

class AdminUserOption {
  final String id;
  final String userId;
  final String name;

  const AdminUserOption({
    required this.id,
    required this.userId,
    required this.name,
  });

  factory AdminUserOption.fromJson(AdminJson json) => AdminUserOption(
    id: adminText(json['id'] ?? json['user_id']),
    userId: adminText(json['user_id'] ?? json['username']),
    name: adminText(json['name'] ?? json['nama'] ?? json['user_id']),
  );
}

class AdminTransaksiItem {
  final String nama;
  final int qty;
  final num harga;
  final num subtotal;

  const AdminTransaksiItem({
    required this.nama,
    required this.qty,
    required this.harga,
    required this.subtotal,
  });

  factory AdminTransaksiItem.fromJson(AdminJson json) {
    final harga = adminNumber(json['harga'] ?? json['price']);
    final qty = adminInt(json['qty'] ?? json['quantity']);
    return AdminTransaksiItem(
      nama: adminText(json['nm_brg'] ?? json['nama'] ?? json['name']),
      qty: qty,
      harga: harga,
      subtotal: adminNumber(json['subtotal'] ?? harga * qty),
    );
  }
}

class AdminTransaksi {
  final String idJual;
  final String tanggal;
  final String status;
  final String namaPembeli;
  final String noHp;
  final String alamat;
  final String kota;
  final String kurir;
  final String paketOngkir;
  final String metodeBayar;
  final String midtransStatus;
  final String midtransPaymentType;
  final String? midtransOrderId;
  final String? midtransTransactionId;
  final String? midtransChannel;
  final String? midtransVaNumber;
  final String? midtransSettlementTime;
  final String buktiBayarUrl;
  final num subtotal;
  final num pajak;
  final num ongkir;
  final num totalBayar;
  final List<AdminTransaksiItem> items;

  const AdminTransaksi({
    required this.idJual,
    required this.tanggal,
    required this.status,
    required this.namaPembeli,
    required this.noHp,
    required this.alamat,
    required this.kota,
    required this.kurir,
    required this.paketOngkir,
    required this.metodeBayar,
    this.midtransStatus = '',
    this.midtransPaymentType = '',
    this.midtransOrderId,
    this.midtransTransactionId,
    this.midtransChannel,
    this.midtransVaNumber,
    this.midtransSettlementTime,
    required this.buktiBayarUrl,
    required this.subtotal,
    required this.pajak,
    required this.ongkir,
    required this.totalBayar,
    required this.items,
  });

  factory AdminTransaksi.fromJson(AdminJson json) {
    final rawItems = json['items'] ?? json['detailjual'] ?? json['details'];
    return AdminTransaksi(
      idJual: adminText(json['id_jual'] ?? json['idJual'] ?? json['id']),
      tanggal: adminText(json['tanggal'] ?? json['created_at']),
      status: adminText(json['status']),
      namaPembeli: adminText(json['nama_pembeli'] ?? json['namaPembeli']),
      noHp: adminText(
        json['no_hp'] ?? json['no_telp'] ?? json['telepon'] ?? json['phone'],
      ),
      alamat: adminText(json['alamat_tujuan'] ?? json['alamat']),
      kota: adminText(json['kota_tujuan'] ?? json['kota']),
      kurir: adminText(json['kurir']),
      paketOngkir: adminText(json['paket_ongkir'] ?? json['paketOngkir']),
      metodeBayar: adminText(json['metode_bayar'] ?? json['metodeBayar']),
      midtransStatus: adminText(
        json['midtrans_status'] ??
            json['transaction_status'] ??
            json['payment_status'] ??
            json['midtransStatus'],
      ),
      midtransPaymentType: adminText(
        json['midtrans_payment_type'] ??
            json['payment_type'] ??
            json['midtransPaymentType'],
      ),
      midtransOrderId: _adminNullableText(
        json['midtrans_order_id'] ?? json['midtransOrderId'],
      ),
      midtransTransactionId: _adminNullableText(
        json['midtrans_transaction_id'] ?? json['midtransTransactionId'],
      ),
      midtransChannel: _adminNullableText(
        json['midtrans_channel'] ?? json['midtransChannel'],
      ),
      midtransVaNumber: _adminNullableText(
        json['midtrans_va_number'] ?? json['midtransVaNumber'],
      ),
      midtransSettlementTime: _adminNullableText(
        json['midtrans_settlement_time'] ?? json['midtransSettlementTime'],
      ),
      buktiBayarUrl: adminText(
        json['bukti_bayar_url'] ?? json['buktiBayarUrl'] ?? json['bukti_bayar'],
      ),
      subtotal: adminNumber(json['subtotal']),
      pajak: adminNumber(json['pajak']),
      ongkir: adminNumber(json['ongkir']),
      totalBayar: adminNumber(json['total_bayar'] ?? json['totalBayar']),
      items: adminMaps(rawItems).map(AdminTransaksiItem.fromJson).toList(),
    );
  }
}

class AdminKonsumenData {
  final List<AdminKonsumen> konsumen;
  final List<AdminUserOption> users;

  const AdminKonsumenData({required this.konsumen, required this.users});
}

class AdminLaporanData {
  final int jumlahTransaksi;
  final num subtotal;
  final num pajak;
  final num ongkir;
  final num grandTotal;
  final String exportExcelUrl;
  final String exportPdfUrl;
  final List<AdminTransaksi> transaksi;

  const AdminLaporanData({
    required this.jumlahTransaksi,
    required this.subtotal,
    required this.pajak,
    required this.ongkir,
    required this.grandTotal,
    required this.exportExcelUrl,
    required this.exportPdfUrl,
    required this.transaksi,
  });

  factory AdminLaporanData.fromJson(AdminJson json) {
    final sources = adminSources(json);
    final rawTransactions = adminValue(sources, const [
      'rows',
      'transaksi',
      'transactions',
      'rekap',
      'data',
    ]);
    return AdminLaporanData(
      jumlahTransaksi: adminInt(
        adminValue(sources, const [
          'jumlah_transaksi',
          'total_transaksi',
          'count_transaksi',
          'jumlah',
        ]),
      ),
      subtotal: adminNumber(
        adminValue(sources, const [
          'total_subtotal',
          'subtotal',
          'sum_subtotal',
        ]),
      ),
      pajak: adminNumber(
        adminValue(sources, const [
          'total_pajak',
          'total_pajak_pb1',
          'pajak',
          'total_pb1',
          'pb1',
        ]),
      ),
      ongkir: adminNumber(
        adminValue(sources, const ['total_ongkir', 'ongkir', 'sum_ongkir']),
      ),
      grandTotal: adminNumber(
        adminValue(sources, const [
          'grand_total',
          'total_omzet',
          'total_bayar',
          'grandTotal',
        ]),
      ),
      exportExcelUrl: adminText(
        adminValue(sources, const ['export_excel_url', 'excel_url']),
      ),
      exportPdfUrl: adminText(
        adminValue(sources, const ['export_pdf_url', 'pdf_url']),
      ),
      transaksi: adminMaps(rawTransactions)
          .map(AdminTransaksi.fromJson)
          .toList(),
    );
  }
}
