import 'package:flutter_test/flutter_test.dart';
import 'package:uts_a112415676/data/menu_data.dart';

void main() {
  tearDown(() => activeProducts = []);

  test('Product.fromJson maps API fields and numeric-string prices', () {
    final product = Product.fromJson({
      'kd_brg': 'BRG-001',
      'nm_brg': 'Moka Latte',
      'detail': 'Espresso dan susu',
      'satuan': 'Cup',
      'harga': '12500.5',
      'stok': '8',
      'category': 'Coffee',
      'tag': 'NEW',
      'berat': 250,
      'gambar_url': '',
      'gambar': 'https://localhost/moka.png',
    });

    expect(product.name, 'Moka Latte');
    expect(product.price, 12500.5);
    expect(product.kdBrg, 'BRG-001');
    expect(product.stok, 8);
    expect(product.berat, 250);
    expect(product.image, 'https://localhost/moka.png');
    expect(findProductById(product.id), isNull);
  });

  test('Product.fromJson uses defaults and cache lookup is safe', () {
    final product = Product.fromJson({
      'kd_brg': '123',
      'nm_brg': 'Teh',
      'harga': 5000,
    });
    activeProducts = [product];

    expect(product.id, 123);
    expect(product.satuan, 'Cup');
    expect(product.stok, 100);
    expect(product.berat, 300);
    expect(findProductById(product.id), same(product));
    expect(findProductById(-1), isNull);
  });
}
