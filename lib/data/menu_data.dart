// lib/menu_data.dart

class Product {
  final int id;
  final String name, detail, image, category, tag;
  final double price;
  final String kdBrg;
  final String satuan;
  final int stok;
  final int berat;

  Product(
    this.id,
    this.name,
    this.detail,
    this.price,
    this.category,
    this.tag,
    this.image, {
    this.kdBrg = '',
    this.satuan = 'Cup',
    this.stok = 100,
    this.berat = 300,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final kdBrg = _stringValue(json['kd_brg']);
    final id =
        _intValue(json['id'] ?? json['id_brg']) ??
        _intValue(kdBrg) ??
        _stableId(kdBrg);
    final imageUrl = _stringValue(json['gambar_url']);

    return Product(
      id,
      _stringValue(json['nm_brg']),
      _stringValue(json['detail']),
      _doubleValue(json['harga']),
      _stringValue(json['category'], fallback: 'Other'),
      _stringValue(json['tag']),
      imageUrl.isNotEmpty ? imageUrl : _stringValue(json['gambar']),
      kdBrg: kdBrg,
      satuan: _stringValue(json['satuan'], fallback: 'Cup'),
      stok: _intValue(json['stok']) ?? 100,
      berat: _intValue(json['berat']) ?? 300,
    );
  }

  static String _stringValue(Object? value, {String fallback = ''}) =>
      value == null ? fallback : value.toString();

  static double _doubleValue(Object? value) {
    if (value is num) return value.toDouble();
    return num.tryParse(value?.toString().trim() ?? '')?.toDouble() ?? 0;
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    final stringValue = value?.toString().trim();
    if (stringValue == null || stringValue.isEmpty) return null;
    return int.tryParse(stringValue) ?? num.tryParse(stringValue)?.toInt();
  }

  static int _stableId(String value) {
    var hash = 0x811c9dc5;
    for (final codeUnit in value.codeUnits) {
      hash = ((hash ^ codeUnit) * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}

List<Product> activeProducts = [];

Product? findProductById(int id) {
  for (final product in activeProducts) {
    if (product.id == id) return product;
  }
  return null;
}

final List<Product> products = [
  Product(
    1,
    "Moka Cloud",
    "Mocha · sea salt cream",
    58000,
    "Signature",
    "BEST",
    "assets/images/menu/moka_cloud.jpg",
  ),
  Product(
    2,
    "Pink Latte",
    "Strawberry · oat milk",
    62000,
    "Signature",
    "NEW",
    "assets/images/menu/pink_latte.jpg",
  ),
  Product(
    3,
    "Iced Latte",
    "Espresso · fresh milk",
    49000,
    "Coffee",
    "",
    "assets/images/menu/iced_latte.jpg",
  ),
  Product(
    4,
    "Mochaccino",
    "Cocoa · double shot",
    54000,
    "Coffee",
    "",
    "assets/images/menu/mochaccino.jpg",
  ),
  Product(
    5,
    "Matcha Float",
    "Pure matcha · vanilla",
    55000,
    "Non-coffee",
    "NEW",
    "assets/images/menu/matcha_float.jpg",
  ),
  Product(
    6,
    "Caramel Macchiato",
    "Espresso · caramel drip",
    52000,
    "Coffee",
    "POPULAR",
    "assets/images/menu/caramel_macchiato.png",
  ),
  Product(
    7,
    "Velvet Shake",
    "Red velvet · cream cheese",
    58000,
    "Non-coffee",
    "",
    "assets/images/menu/velvet_shake.png",
  ),
  Product(
    8,
    "Espresso Single",
    "Pure dark arabica blend",
    35000,
    "Coffee",
    "",
    "assets/images/menu/espresso.png",
  ),
  Product(
    9,
    "Moka Toast Nutella",
    "Crispy toast · hazelnut",
    42000,
    "Signature",
    "SNACK",
    "assets/images/menu/moka_toast_nutella.png",
  ),
  Product(
    10,
    "Peach Cold Brew",
    "Cold brew · peach tea",
    48000,
    "Coffee",
    "FRESH",
    "assets/images/menu/peach_cold_brew.png",
  ),
  Product(
    11,
    "Es Teh Ajib",
    "Es Teh · JUMBO",
    5000,
    "Non-coffee",
    "JUMBO",
    "assets/images/menu/esteh_ajib.png",
  ),
];
