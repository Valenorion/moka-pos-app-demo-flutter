class CityOption {
  final String id;
  final String label;
  final String cityName;
  final String provinceName;

  const CityOption({
    required this.id,
    required this.label,
    required this.cityName,
    required this.provinceName,
  });

  factory CityOption.fromJson(Map<String, dynamic> json) {
    final cityName = _stringValue(
      json['city_name'] ?? json['cityName'] ?? json['city'] ?? json['name'],
    );
    final provinceName = _stringValue(
      json['province_name'] ?? json['provinceName'] ?? json['province'],
    );
    final label = _stringValue(json['label']);
    return CityOption(
      id: _stringValue(
        json['id'] ??
            json['city_id'] ??
            json['destination_id'] ??
            json['id_kota'],
      ),
      label: label.isNotEmpty
          ? label
          : [
              cityName,
              provinceName,
            ].where((part) => part.isNotEmpty).join(', '),
      cityName: cityName,
      provinceName: provinceName,
    );
  }
}

class ShippingOption {
  final String courier;
  final String service;
  final String description;
  final double cost;
  final String etd;

  const ShippingOption({
    required this.courier,
    required this.service,
    required this.description,
    required this.cost,
    required this.etd,
  });

  factory ShippingOption.fromJson(Map<String, dynamic> json) {
    final dynamic rawCost = json['cost'] ?? json['value'];
    var cost = _doubleValue(rawCost);
    var etd = _stringValue(json['etd'] ?? json['estimate']);
    if (rawCost is Map) {
      cost = _doubleValue(rawCost['value'] ?? rawCost['cost']);
      if (etd.isEmpty) etd = _stringValue(rawCost['etd']);
    } else if (rawCost is List && rawCost.isNotEmpty && rawCost.first is Map) {
      final costData = Map<String, dynamic>.from(rawCost.first as Map);
      cost = _doubleValue(costData['value'] ?? costData['cost']);
      if (etd.isEmpty) etd = _stringValue(costData['etd']);
    }
    return ShippingOption(
      courier: _stringValue(json['courier'] ?? json['code']),
      service: _stringValue(json['service'] ?? json['code']),
      description: _stringValue(
        json['description'] ?? json['name'],
        fallback: _stringValue(json['service'] ?? json['code']),
      ),
      cost: cost,
      etd: etd,
    );
  }
}

class TransaksiItem {
  final String kdBrg;
  final String nmBrg;
  final double harga;
  final int qty;
  final double subtotal;

  const TransaksiItem({
    required this.kdBrg,
    required this.nmBrg,
    required this.harga,
    required this.qty,
    required this.subtotal,
  });

  factory TransaksiItem.fromJson(Map<String, dynamic> json) {
    final harga = _doubleValue(json['harga'] ?? json['price']);
    final qty = _intValue(json['qty'] ?? json['quantity']);
    final rawSubtotal = json['subtotal'];
    return TransaksiItem(
      kdBrg: _stringValue(json['kd_brg'] ?? json['kdBrg']),
      nmBrg: _stringValue(json['nm_brg'] ?? json['nmBrg'] ?? json['name']),
      harga: harga,
      qty: qty,
      subtotal: rawSubtotal == null ? harga * qty : _doubleValue(rawSubtotal),
    );
  }

  Map<String, dynamic> toJson() => {
    'kd_brg': kdBrg,
    'nm_brg': nmBrg,
    'harga': harga,
    'qty': qty,
    'subtotal': subtotal,
  };
}

class TransaksiModel {
  final String idJual;
  final String tanggal;
  final int userId;
  final int konsumenId;
  final String namaPembeli;
  final String alamatTujuan;
  final String kotaTujuan;
  final String kurir;
  final String paketOngkir;
  final int totalBerat;
  final double subtotal;
  final double pajak;
  final double ongkir;
  final double totalBayar;
  final String metodeBayar;
  final double jumlahBayar;
  final double kembalian;
  final String buktiBayar;
  final String buktiBayarUrl;
  final String status;
  final String? midtransOrderId;
  final String? snapToken;
  final String? paymentUrl;
  final String? midtransStatus;
  final String? midtransPaymentType;
  final String? midtransTransactionId;
  final String? midtransChannel;
  final String? midtransVaNumber;
  final String? midtransSettlementTime;
  final List<TransaksiItem> items;

  const TransaksiModel({
    required this.idJual,
    required this.tanggal,
    required this.userId,
    required this.konsumenId,
    required this.namaPembeli,
    required this.alamatTujuan,
    required this.kotaTujuan,
    required this.kurir,
    required this.paketOngkir,
    required this.totalBerat,
    required this.subtotal,
    required this.pajak,
    required this.ongkir,
    required this.totalBayar,
    required this.metodeBayar,
    required this.jumlahBayar,
    required this.kembalian,
    required this.buktiBayar,
    required this.buktiBayarUrl,
    required this.status,
    required this.items,
    this.midtransOrderId,
    this.snapToken,
    this.paymentUrl,
    this.midtransStatus,
    this.midtransPaymentType,
    this.midtransTransactionId,
    this.midtransChannel,
    this.midtransVaNumber,
    this.midtransSettlementTime,
  });

  TransaksiModel copyWith({
    String? midtransOrderId,
    String? midtransStatus,
    String? midtransPaymentType,
    String? midtransTransactionId,
    String? midtransChannel,
    String? midtransVaNumber,
    String? midtransSettlementTime,
  }) {
    return TransaksiModel(
      idJual: idJual,
      tanggal: tanggal,
      userId: userId,
      konsumenId: konsumenId,
      namaPembeli: namaPembeli,
      alamatTujuan: alamatTujuan,
      kotaTujuan: kotaTujuan,
      kurir: kurir,
      paketOngkir: paketOngkir,
      totalBerat: totalBerat,
      subtotal: subtotal,
      pajak: pajak,
      ongkir: ongkir,
      totalBayar: totalBayar,
      metodeBayar: metodeBayar,
      jumlahBayar: jumlahBayar,
      kembalian: kembalian,
      buktiBayar: buktiBayar,
      buktiBayarUrl: buktiBayarUrl,
      status: status,
      items: items,
      midtransOrderId: midtransOrderId ?? this.midtransOrderId,
      snapToken: snapToken,
      paymentUrl: paymentUrl,
      midtransStatus: midtransStatus ?? this.midtransStatus,
      midtransPaymentType: midtransPaymentType ?? this.midtransPaymentType,
      midtransTransactionId:
          midtransTransactionId ?? this.midtransTransactionId,
      midtransChannel: midtransChannel ?? this.midtransChannel,
      midtransVaNumber: midtransVaNumber ?? this.midtransVaNumber,
      midtransSettlementTime:
          midtransSettlementTime ?? this.midtransSettlementTime,
    );
  }

  factory TransaksiModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] ?? json['detailjual'] ?? json['details'];
    return TransaksiModel(
      idJual: _stringValue(json['idJual'] ?? json['id_jual'] ?? json['id']),
      tanggal: _stringValue(json['tanggal'] ?? json['created_at']),
      userId: _intValue(json['userId'] ?? json['user_id']),
      konsumenId: _intValue(json['konsumenId'] ?? json['konsumen_id']),
      namaPembeli: _stringValue(json['namaPembeli'] ?? json['nama_pembeli']),
      alamatTujuan: _stringValue(json['alamatTujuan'] ?? json['alamat_tujuan']),
      kotaTujuan: _stringValue(json['kotaTujuan'] ?? json['kota_tujuan']),
      kurir: _stringValue(json['kurir']),
      paketOngkir: _stringValue(json['paketOngkir'] ?? json['paket_ongkir']),
      totalBerat: _intValue(json['totalBerat'] ?? json['total_berat']),
      subtotal: _doubleValue(json['subtotal']),
      pajak: _doubleValue(json['pajak']),
      ongkir: _doubleValue(json['ongkir']),
      totalBayar: _doubleValue(json['totalBayar'] ?? json['total_bayar']),
      metodeBayar: _stringValue(json['metodeBayar'] ?? json['metode_bayar']),
      jumlahBayar: _doubleValue(json['jumlahBayar'] ?? json['jumlah_bayar']),
      kembalian: _doubleValue(json['kembalian']),
      buktiBayar: _stringValue(json['buktiBayar'] ?? json['bukti_bayar']),
      buktiBayarUrl: _stringValue(
        json['buktiBayarUrl'] ?? json['bukti_bayar_url'],
      ),
      status: _stringValue(json['status']),
      midtransOrderId: _nullableString(
        json['midtrans_order_id'] ??
            json['order_id'] ??
            json['midtransOrderId'],
      ),
      snapToken: _nullableString(json['snap_token'] ?? json['snapToken']),
      paymentUrl: _nullableString(
        json['payment_url'] ??
            json['redirect_url'] ??
            json['snap_url'] ??
            json['paymentUrl'] ??
            json['redirectUrl'],
      ),
      midtransStatus: _nullableString(
        json['midtrans_status'] ??
            json['transaction_status'] ??
            json['payment_status'] ??
            json['midtransStatus'],
      ),
      midtransPaymentType: _nullableString(
        json['midtrans_payment_type'] ??
            json['payment_type'] ??
            json['midtransPaymentType'],
      ),
      midtransTransactionId: _nullableString(
        json['midtrans_transaction_id'] ?? json['midtransTransactionId'],
      ),
      midtransChannel: _nullableString(
        json['midtrans_channel'] ?? json['midtransChannel'],
      ),
      midtransVaNumber: _nullableString(
        json['midtrans_va_number'] ?? json['midtransVaNumber'],
      ),
      midtransSettlementTime: _nullableString(
        json['midtrans_settlement_time'] ?? json['midtransSettlementTime'],
      ),
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) =>
                      TransaksiItem.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
    );
  }
}

String _stringValue(Object? value, {String fallback = ''}) =>
    value == null ? fallback : value.toString();

String? _nullableString(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

int _intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  final stringValue = value?.toString().trim() ?? '';
  return int.tryParse(stringValue) ?? num.tryParse(stringValue)?.toInt() ?? 0;
}

double _doubleValue(Object? value) {
  if (value is num) return value.toDouble();
  return num.tryParse(value?.toString().trim() ?? '')?.toDouble() ?? 0;
}
