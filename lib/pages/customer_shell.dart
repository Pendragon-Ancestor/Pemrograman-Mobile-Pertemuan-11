import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/catalog_repository.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'admin_page.dart';

/// Menentukan halaman berdasarkan peran pengguna pada dokumen users/{uid}.
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: ProfileService.watch(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: EmptyState(
              icon: Icons.error_outline,
              message: 'Gagal memuat profil.\n${snapshot.error}',
            ),
          );
        }
        final profile = snapshot.data;
        if ((profile?['role'] as String?) == 'admin') {
          return AdminPage(user: user, profile: profile);
        }
        return CustomerShell(user: user, profile: profile);
      },
    );
  }
}

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key, required this.user, this.profile});

  final User user;
  final Map<String, dynamic>? profile;

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      CatalogPage(user: widget.user),
      OrdersPage(user: widget.user),
      AccountPage(user: widget.user, profile: widget.profile),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: _BottomNav(
        index: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const _items = ['Katalog', 'Pesanan', 'Akun'];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: line)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(_items.length, (i) {
            final active = i == index;
            return Expanded(
              child: InkWell(
                onTap: () => onChanged(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: active ? orange : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Text(
                    _items[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? navy : muted,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, required this.user});

  final User user;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _repo = CatalogRepository();
  final _search = TextEditingController();
  String _category = 'Semua';
  late Stream<List<Product>> _stream;

  @override
  void initState() {
    super.initState();
    // Stream dibuat sekali di luar build agar tidak berlangganan berulang.
    _stream = _repo.watch();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _selectCategory(String category) {
    setState(() {
      _category = category;
      _stream = _repo.watch(category: category);
    });
  }

  Future<void> _order(Product product) async {
    await OrderRepository().create(
      product: product,
      uid: widget.user.uid,
      email: widget.user.email ?? '',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product.name} masuk ke pesanan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Text(
              'Katalog',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: ink),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: TextField(
              controller: _search,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Cari produk',
                prefixIcon: const Icon(Icons.search, size: 20, color: muted),
                filled: true,
                fillColor: surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: navy, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              children: [
                for (final category in ['Semua', ...kCategories])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _Chip(
                      label: category,
                      active: category == _category,
                      onTap: () => _selectCategory(category),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: line),
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off,
                    message: 'Gagal membaca data.\n${snapshot.error}',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final products = snapshot.data!
                    .where((p) =>
                        query.isEmpty ||
                        p.name.toLowerCase().contains(query) ||
                        p.category.toLowerCase().contains(query))
                    .toList();
                if (products.isEmpty) {
                  return const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    message: 'Belum ada produk pada kategori ini.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  itemCount: products.length,
                  itemBuilder: (context, i) {
                    final product = products[i];
                    return ProductRow(
                      initial: product.initial,
                      title: product.name,
                      subtitle: product.category,
                      price: rupiah(product.price),
                      onTap: () => _order(product),
                      trailing: const Icon(Icons.add_circle_outline, color: navy, size: 22),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: active ? navy : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? navy : line, width: 1.5),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : ink,
          ),
        ),
      ),
    );
  }
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key, required this.user});

  final User user;

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late final Stream<List<OrderItem>> _stream =
      OrderRepository().watchMine(widget.user.uid);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 8),
            child: Text(
              'Pesanan',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: ink),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<OrderItem>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(icon: Icons.cloud_off, message: '${snapshot.error}');
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final orders = snapshot.data!;
                if (orders.isEmpty) {
                  return const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    message: 'Belum ada pesanan.\nKetuk produk di katalog untuk memesan.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: line),
                  itemBuilder: (context, i) {
                    final order = orders[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      title: Text(
                        order.name,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: ink),
                      ),
                      subtitle: Text('${order.qty} item', style: const TextStyle(color: muted)),
                      trailing: Text(
                        rupiah(order.total),
                        style: const TextStyle(fontWeight: FontWeight.w600, color: ink),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.user, this.profile});

  final User user;
  final Map<String, dynamic>? profile;

  @override
  Widget build(BuildContext context) {
    final name = (profile?['name'] as String?) ?? user.displayName ?? 'Pengguna';
    final role = (profile?['role'] as String?) ?? 'pelanggan';
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Akun',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: ink),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Container(
                  height: 56,
                  width: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: navy,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    name[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink),
                      ),
                      const SizedBox(height: 2),
                      Text(user.email ?? '-', style: const TextStyle(fontSize: 13, color: muted)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          role == 'admin' ? 'Admin' : 'Pelanggan',
                          style: const TextStyle(fontSize: 11.5, color: navy, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            OutlinedButton(
              onPressed: () => AuthService().signOut(),
              child: const Text('Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}
