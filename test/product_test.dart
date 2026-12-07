import 'package:flutter_test/flutter_test.dart';
import 'package:rak_katalog/models/product.dart';

void main() {
  test('rupiah memakai pemisah ribuan titik', () {
    expect(rupiah(685000), 'Rp 685.000');
    expect(rupiah(48000), 'Rp 48.000');
    expect(rupiah(0), 'Rp 0');
  });

  test('inisial produk jatuh ke ? saat nama kosong', () {
    const product = Product(id: 'x', name: '', category: 'Audio', price: 1);
    expect(product.initial, '?');
    const named = Product(id: 'y', name: 'keyboard', category: 'Audio', price: 1);
    expect(named.initial, 'K');
  });
}
