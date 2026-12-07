import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product.dart';

/// Profil pengguna: dokumen users/{uid} menyimpan nama dan peran.
class ProfileService {
  static final CollectionReference<Map<String, dynamic>> _users =
      FirebaseFirestore.instance.collection('users');

  static Stream<Map<String, dynamic>?> watch(String uid) => _users
      .doc(uid)
      .snapshots()
      .map((doc) => doc.data());

  static Future<void> create(String uid, Map<String, dynamic> data) =>
      _users.doc(uid).set({...data, 'createdAt': FieldValue.serverTimestamp()});
}

/// Lapisan akses data katalog produk.
class CatalogRepository {
  CatalogRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _products =>
      _db.collection('products');

  /// Pembacaan waktu nyata. Filter kategori memakai kueri `where` satu field
  /// (tanpa composite index); pengurutan dilakukan di sisi klien.
  Stream<List<Product>> watch({String category = 'Semua'}) {
    final query = category == 'Semua'
        ? _products
        : _products.where('category', isEqualTo: category);
    return query.snapshots().map((snapshot) {
      final items = snapshot.docs.map(Product.fromDoc).toList();
      items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return items;
    });
  }

  Future<void> add(Product product) => _products.add(product.toMap());

  Future<void> update(Product product) =>
      _products.doc(product.id).set(product.toMap(), SetOptions(merge: true));

  Future<void> delete(String id) => _products.doc(id).delete();
}

/// Pesanan pelanggan; dokumen menyimpan userId pemilik.
class OrderRepository {
  OrderRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');

  Stream<List<OrderItem>> watchMine(String uid) => _orders
      .where('userId', isEqualTo: uid)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(OrderItem.fromDoc).toList());

  Future<void> create({
    required Product product,
    required String uid,
    required String email,
    int qty = 1,
  }) =>
      _orders.add({
        'userId': uid,
        'userEmail': email,
        'productId': product.id,
        'productName': product.name,
        'price': product.price,
        'qty': qty,
        'total': product.price * qty,
        'status': 'baru',
        'createdAt': FieldValue.serverTimestamp(),
      });
}
