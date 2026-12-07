import 'package:cloud_firestore/cloud_firestore.dart';

/// Kategori katalog; dipakai chip filter dan pilihan pada formulir produk.
const List<String> kCategories = ['Keyboard', 'Audio', 'Meja kerja', 'Alat tulis'];

/// Format ribuan gaya Indonesia: 685000 -> "Rp 685.000".
String rupiah(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return 'Rp $buffer';
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    this.image = '',
  });

  final String id;
  final String name;
  final String category;
  final int price;
  final String image;

  /// Nilai cadangan dipakai agar aplikasi tidak berhenti saat field kosong.
  factory Product.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Product(
      id: doc.id,
      name: (data['name'] as String?) ?? 'Tanpa nama',
      category: (data['category'] as String?) ?? 'Lainnya',
      price: (data['price'] as num?)?.toInt() ?? 0,
      image: (data['image'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'price': price,
        'image': image,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  String get initial => name.isEmpty ? '?' : name[0].toUpperCase();
}

class OrderItem {
  const OrderItem({required this.name, required this.qty, required this.total});

  final String name;
  final int qty;
  final int total;

  factory OrderItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return OrderItem(
      name: (data['productName'] as String?) ?? 'Produk',
      qty: (data['qty'] as num?)?.toInt() ?? 1,
      total: (data['total'] as num?)?.toInt() ?? 0,
    );
  }
}
