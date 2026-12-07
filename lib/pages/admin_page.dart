import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/catalog_repository.dart';
import '../theme.dart';
import '../widgets/ui.dart';

/// Halaman pengelolaan produk, hanya tercapai bila users/{uid}.role == 'admin'.
class AdminPage extends StatefulWidget {
  const AdminPage({super.key, required this.user, this.profile});

  final User user;
  final Map<String, dynamic>? profile;

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final _repo = CatalogRepository();
  late final Stream<List<Product>> _stream = _repo.watch();

  Future<void> _openForm([Product? product]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ProductFormPage(product: product)),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(product == null ? 'Produk ditambahkan.' : 'Produk diperbarui.')),
      );
    }
  }

  Future<void> _delete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('${product.name} akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repo.delete(product.id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RakHeader(
            title: 'Kelola produk',
            badge: 'Admin',
            onLogout: () => AuthService().signOut(),
          ),
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off,
                    message: 'Gagal membaca produk.\n${snapshot.error}',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final products = snapshot.data!;
                if (products.isEmpty) {
                  return const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    message: 'Belum ada produk. Tambahkan produk pertama.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final product = products[i];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: line),
                        boxShadow: const [
                          BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 2)),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  rupiah(product.price),
                                  style: const TextStyle(fontSize: 13.5, color: muted),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  product.category,
                                  style: const TextStyle(fontSize: 12, color: muted),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _openForm(product),
                            icon: const Icon(Icons.edit_outlined, color: navy, size: 20),
                            tooltip: 'Ubah',
                          ),
                          IconButton(
                            onPressed: () => _delete(product),
                            icon: const Icon(Icons.delete_outline, color: danger, size: 20),
                            tooltip: 'Hapus',
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: PrimaryButton(label: 'Tambah produk', onPressed: () => _openForm()),
          ),
        ],
      ),
    );
  }
}

class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, this.product});

  final Product? product;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _repo = CatalogRepository();
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _price = TextEditingController(
    text: widget.product == null ? '' : widget.product!.price.toString(),
  );
  late final _image = TextEditingController(text: widget.product?.image ?? '');
  late String _category = widget.product?.category ?? kCategories.first;
  String? _priceError;
  bool _saving = false;

  bool get _isEdit => widget.product != null;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _image.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final price = int.tryParse(_price.text.trim()) ?? 0;
    setState(() {
      _priceError = price <= 0 ? 'Harga harus lebih dari 0.' : null;
    });
    if (_name.text.trim().isEmpty || price <= 0) {
      if (_name.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nama produk wajib diisi.')),
        );
      }
      return;
    }
    setState(() => _saving = true);
    final product = Product(
      id: widget.product?.id ?? '',
      name: _name.text.trim(),
      category: _category,
      price: price,
      image: _image.text.trim(),
    );
    try {
      if (_isEdit) {
        await _repo.update(product);
      } else {
        await _repo.add(product);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: TextButton.styleFrom(
                          foregroundColor: navy,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          alignment: Alignment.centerLeft,
                        ),
                        child: const Text('Kembali'),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isEdit ? 'Ubah produk' : 'Tambah produk',
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: ink),
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: line),
                      const SizedBox(height: 20),
                      LabeledField(
                        label: 'Nama produk',
                        controller: _name,
                        hint: 'Mouse Nirkabel',
                      ),
                      LabeledField(
                        label: 'Harga (Rp)',
                        controller: _price,
                        hint: '0',
                        keyboardType: TextInputType.number,
                        error: _priceError,
                      ),
                      const Text(
                        'Kategori',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: ink),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        items: [
                          for (final category in kCategories)
                            DropdownMenuItem(value: category, child: Text(category)),
                        ],
                        onChanged: (value) => setState(() => _category = value ?? kCategories.first),
                        decoration: const InputDecoration(),
                      ),
                      const SizedBox(height: 16),
                      LabeledField(
                        label: 'URL gambar',
                        controller: _image,
                        hint: 'https://',
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: PrimaryButton(
                  label: 'Simpan produk',
                  loading: _saving,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
