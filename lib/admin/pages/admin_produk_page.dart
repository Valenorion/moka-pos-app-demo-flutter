import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/user_model.dart';
import '../../widgets/product_image.dart';
import '../admin_theme.dart';
import '../models/admin_models.dart';
import '../services/admin_service.dart';
import '../../theme/moka_motion.dart';
import '../widgets/admin_components.dart';

class AdminProdukPage extends StatefulWidget {
  final UserModel? session;

  const AdminProdukPage({super.key, this.session});

  @override
  State<AdminProdukPage> createState() => _AdminProdukPageState();
}

class _AdminProdukPageState extends State<AdminProdukPage> {
  List<AdminProduk> _products = [];
  final _searchController = TextEditingController();
  String _category = 'Semua';
  bool _isLoading = true;
  String? _error;

  static const _categories = ['Semua', 'Signature', 'Coffee', 'Non-coffee'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final products = await AdminService.fetchProduk();
      if (!mounted) return;
      setState(() {
        _products = products;
        _isLoading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  List<AdminProduk> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();
    return _products.where((product) {
      final matchesCategory =
          _category == 'Semua' ||
          product.category.toLowerCase() == _category.toLowerCase();
      final matchesQuery =
          query.isEmpty ||
          product.nmBrg.toLowerCase().contains(query) ||
          product.kdBrg.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  Future<void> _showProductForm({AdminProduk? product}) async {
    await showMokaSheet<void>(
      context: context,
      builder: (context) => _ProductFormSheet(
        product: product,
        onSave: (payload, image) async {
          await AdminService.saveProduk(
            payload: payload,
            action: product == null ? 'create' : 'update',
            image: image,
          );
        },
      ),
    );
    if (mounted) _load();
  }

  Future<void> _deleteProduct(AdminProduk product) async {
    final confirmed = await showMokaDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminColors.surface,
        title: const Text('Hapus produk?'),
        content: Text('Produk "${product.nmBrg}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await AdminService.deleteProduk(
        product.kdBrg.isNotEmpty ? product.kdBrg : product.id,
      );
      if (!mounted) return;
      _showMessage('Produk berhasil dihapus.');
      await _load();
    } on Exception catch (error) {
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AdminColors.mochaDark),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleProducts = _filteredProducts;
    return Column(
      children: [
        AdminTopHeader(
          session: widget.session,
          onRefresh: _load,
          trailing: AdminRetroButton(
            label: '+ Produk',
            compact: true,
            onPressed: () => _showProductForm(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AdminColors.mochaDark,
            backgroundColor: AdminColors.warmCream,
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
              children: [
                const AdminPageTitle(
                  title: 'Produk',
                  subtitle: 'Kelola katalog, harga, dan persediaan.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau kode produk',
                    hintStyle: GoogleFonts.dmSans(
                      color: AdminColors.mutedTaupe,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AdminColors.softBrown,
                    ),
                    filled: true,
                    fillColor: AdminColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AdminColors.warmBorder,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AdminColors.warmBorder,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _categories.map((category) {
                      final selected = _category == category;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _category = category),
                          selectedColor: AdminColors.pastelPink,
                          backgroundColor: AdminColors.surface,
                          side: BorderSide(
                            color: selected
                                ? AdminColors.mochaDark
                                : AdminColors.warmBorder,
                          ),
                          labelStyle: GoogleFonts.dmSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AdminColors.mochaDark,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AdminColors.mochaDark,
                      ),
                    ),
                  )
                else if (_error != null)
                  _ProductsError(message: _error!, onRetry: _load)
                else if (visibleProducts.isEmpty)
                  const AdminCard(
                    child: Center(child: Text('Produk tidak ditemukan.')),
                  )
                else
                  ...visibleProducts.asMap().entries.map((entry) {
                    final product = entry.value;
                    return MokaStaggerItem(
                      index: entry.key,
                      playKey: _category,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ProductCard(
                          product: product,
                          onEdit: () => _showProductForm(product: product),
                          onDelete: () => _deleteProduct(product),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProductsError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ProductsError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => AdminCard(
    child: Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        AdminRetroButton(label: 'Coba Lagi', compact: true, onPressed: onRetry),
      ],
    ),
  );
}

class _ProductCard extends StatelessWidget {
  final AdminProduk product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProductCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final critical = product.stok <= 5;
    final low = !critical && product.stok <= product.stokMin;
    final stockLabel = critical
        ? 'Stok Kritis · ${product.stok}'
        : low
        ? 'Stok Tipis · ${product.stok}'
        : 'Stok Aman · ${product.stok}';
    final code = product.kdBrg.isEmpty ? product.id : product.kdBrg;
    final displayCode = code.toUpperCase().startsWith('PRD-')
        ? code
        : 'PRD-$code';
    return AdminCard(
      padding: const EdgeInsets.all(12),
      radius: 16,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ProductImage(
              imagePath: product.gambar,
              width: 56,
              height: 56,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$displayCode · ${product.category}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.pixelifySans(
                    fontSize: 12,
                    color: AdminColors.softBrown,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  product.nmBrg,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.bold,
                    color: AdminColors.mochaDark,
                  ),
                ),
                Text(
                  '${formatRupiah(product.harga)} · ${product.berat} g',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: AdminColors.softBrown,
                  ),
                ),
                const SizedBox(height: 4),
                AdminStatusBadge(label: stockLabel, stockCritical: critical),
              ],
            ),
          ),
          const SizedBox(width: 2),
          IconButton(
            tooltip: 'Edit produk',
            visualDensity: VisualDensity.compact,
            onPressed: onEdit,
            icon: const Icon(
              Icons.edit_outlined,
              size: 19,
              color: AdminColors.mochaDark,
            ),
          ),
          IconButton(
            tooltip: 'Hapus produk',
            visualDensity: VisualDensity.compact,
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline,
              size: 19,
              color: AdminColors.criticalForeground,
            ),
          ),
        ],
      ),
    );
  }
}

typedef _SaveProduct = Future<void> Function(AdminJson payload, XFile? image);

class _ProductFormSheet extends StatefulWidget {
  final AdminProduk? product;
  final _SaveProduct onSave;

  const _ProductFormSheet({required this.product, required this.onSave});

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;
  late String _category;
  XFile? _image;
  Uint8List? _imageBytes;
  bool _isSaving = false;

  static const _categories = ['Signature', 'Coffee', 'Non-coffee'];

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _controllers = {
      'kd_brg': TextEditingController(text: product?.kdBrg ?? ''),
      'nm_brg': TextEditingController(text: product?.nmBrg ?? ''),
      'detail': TextEditingController(text: product?.detail ?? ''),
      'harga': TextEditingController(text: product?.harga.toString() ?? ''),
      'harga_beli': TextEditingController(
        text: product?.hargaBeli.toString() ?? '',
      ),
      'satuan': TextEditingController(text: product?.satuan ?? 'Cup'),
      'tag': TextEditingController(text: product?.tag ?? ''),
      'stok': TextEditingController(text: product?.stok.toString() ?? '0'),
      'stok_min': TextEditingController(
        text: product?.stokMin.toString() ?? '10',
      ),
      'berat': TextEditingController(text: product?.berat.toString() ?? '300'),
      'gambar': TextEditingController(text: product?.gambar ?? ''),
    };
    _category = _categories.contains(product?.category)
        ? product!.category
        : _categories.first;
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _chooseImage(ImageSource source) async {
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _image = image;
        _imageBytes = bytes;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024 * 1024) {
      final kilobytes = (bytes / 1024).round();
      return '$kilobytes KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _removeImageChoice() {
    setState(() {
      if (_image != null) {
        _image = null;
        _imageBytes = null;
      } else {
        _controllers['gambar']!.clear();
      }
    });
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final product = widget.product;
    final payload = <String, dynamic>{
      if (product != null) 'id': product.id,
      for (final key in [
        'kd_brg',
        'nm_brg',
        'detail',
        'satuan',
        'tag',
        'gambar',
      ])
        key: _controllers[key]!.text.trim(),
      'category': _category,
      'harga': num.tryParse(_controllers['harga']!.text.trim()) ?? 0,
      'harga_beli': num.tryParse(_controllers['harga_beli']!.text.trim()) ?? 0,
      'stok': int.tryParse(_controllers['stok']!.text.trim()) ?? 0,
      'stok_min': int.tryParse(_controllers['stok_min']!.text.trim()) ?? 0,
      'berat': int.tryParse(_controllers['berat']!.text.trim()) ?? 0,
    };
    setState(() => _isSaving = true);
    try {
      await widget.onSave(payload, _image);
      if (mounted) Navigator.pop(context);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AdminColors.mochaDark,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _field(
    String key,
    String label, {
    bool required = false,
    int lines = 1,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: _controllers[key],
        maxLines: lines,
        onChanged: onChanged,
        keyboardType:
            const {
              'harga',
              'harga_beli',
              'stok',
              'stok_min',
              'berat',
            }.contains(key)
            ? TextInputType.number
            : TextInputType.text,
        validator: required
            ? (value) =>
                  value == null || value.trim().isEmpty ? 'Wajib diisi' : null
            : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.dmSans(color: AdminColors.softBrown),
          filled: true,
          fillColor: AdminColors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AdminColors.warmBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AdminColors.warmBorder),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final imagePath = _controllers['gambar']!.text.trim();
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        decoration: const BoxDecoration(
          color: AdminColors.warmCream,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              18,
              18,
              18,
              MediaQuery.of(context).viewInsets.bottom + 22,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product == null ? 'Tambah Produk' : 'Edit Produk',
                      style: GoogleFonts.pixelifySans(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AdminColors.mochaDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Text(
                'Foto Produk',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AdminColors.mochaDark,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 150,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AdminColors.surface,
                  border: Border.all(color: AdminColors.warmBorder, width: 1.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _imageBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          _imageBytes!,
                          width: double.infinity,
                          height: 150,
                          fit: BoxFit.cover,
                        ),
                      )
                    : imagePath.isNotEmpty
                    ? ProductImage(
                        imagePath: imagePath,
                        width: double.infinity,
                        height: 150,
                        borderRadius: BorderRadius.circular(14),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add_photo_alternate_outlined,
                            color: AdminColors.softBrown,
                            size: 34,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Foto produk akan disimpan ke uploads/produk',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              color: AdminColors.softBrown,
                            ),
                          ),
                        ],
                      ),
              ),
              if (_image != null || imagePath.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _image == null
                              ? 'Foto lama'
                              : '${_image!.name} · '
                                    '${_formatFileSize(_imageBytes!.length)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            fontSize: 10,
                            color: AdminColors.softBrown,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _removeImageChoice,
                        icon: const Icon(Icons.close, size: 14),
                        label: Text(
                          _image == null ? 'Hapus foto' : 'Hapus pilihan',
                          style: GoogleFonts.dmSans(fontSize: 10),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: AdminColors.criticalForeground,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _chooseImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text(
                        'Pilih dari Galeri',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AdminColors.mochaDark,
                        side: const BorderSide(color: AdminColors.warmBorder),
                        backgroundColor: AdminColors.surface,
                      ),
                    ),
                  ),
                  if (!kIsWeb) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _chooseImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text(
                          'Kamera',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AdminColors.mochaDark,
                          side: const BorderSide(color: AdminColors.warmBorder),
                          backgroundColor: AdminColors.surface,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              _field('kd_brg', 'Kode Produk', required: true),
              _field('harga', 'Harga Jual', required: true),
              _field('harga_beli', 'Harga Beli', required: true),
              _field('nm_brg', 'Nama Produk', required: true),
              _field('detail', 'Detail', lines: 2),
              _field('satuan', 'Satuan', required: true),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: _categories
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
              ),
              _field('tag', 'Tag'),
              _field('stok', 'Stok', required: true),
              _field('stok_min', 'Stok Min', required: true),
              _field('berat', 'Berat (g)', required: true),
              Material(
                color: Colors.transparent,
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Opsi lanjutan (path asset bawaan)',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AdminColors.softBrown,
                    ),
                  ),
                  children: [
                    _field(
                      'gambar',
                      'Path gambar assets/ (opsional)',
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
              ),
              AdminRetroButton(
                label: 'Simpan Produk →',
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
