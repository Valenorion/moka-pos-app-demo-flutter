import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/user_model.dart';
import '../admin_theme.dart';
import '../models/admin_models.dart';
import '../services/admin_service.dart';
import '../../theme/moka_motion.dart';
import '../widgets/admin_components.dart';

class AdminKonsumenPage extends StatefulWidget {
  final UserModel? session;

  const AdminKonsumenPage({super.key, this.session});

  @override
  State<AdminKonsumenPage> createState() => _AdminKonsumenPageState();
}

class _AdminKonsumenPageState extends State<AdminKonsumenPage> {
  List<AdminKonsumen> _customers = [];
  List<AdminUserOption> _users = [];
  final _searchController = TextEditingController();
  bool _isLoading = true;
  String? _error;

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
      final result = await AdminService.fetchKonsumen();
      if (!mounted) return;
      setState(() {
        _customers = result.konsumen;
        _users = result.users;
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

  List<AdminKonsumen> get _filteredCustomers {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _customers;
    return _customers.where((customer) {
      return customer.nama.toLowerCase().contains(query) ||
          customer.email.toLowerCase().contains(query) ||
          customer.noHp.toLowerCase().contains(query) ||
          customer.userId.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _showForm({AdminKonsumen? customer}) async {
    await showMokaSheet<void>(
      context: context,
      builder: (context) => _CustomerFormSheet(
        customer: customer,
        users: _users,
        onSave: (payload) => AdminService.saveKonsumen(
          payload: payload,
          action: customer == null ? 'create' : 'update',
        ),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _deleteCustomer(AdminKonsumen customer) async {
    final confirmed = await showMokaDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminColors.surface,
        title: const Text('Hapus konsumen?'),
        content: Text('Data "${customer.nama}" akan dihapus.'),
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
      await AdminService.deleteKonsumen(customer.id);
      if (!mounted) return;
      _showMessage('Konsumen berhasil dihapus.');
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
    final visibleCustomers = _filteredCustomers;
    return Column(
      children: [
        AdminTopHeader(
          session: widget.session,
          onRefresh: _load,
          trailing: AdminRetroButton(
            label: '+ Konsumen',
            compact: true,
            onPressed: () => _showForm(),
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
                  title: 'Konsumen',
                  subtitle: 'Kelola profil dan informasi pelanggan.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cari nama, email, atau no. HP',
                    hintStyle: GoogleFonts.dmSans(
                      color: AdminColors.mutedTaupe,
                    ),
                    prefixIcon: const Icon(Icons.search),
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
                  AdminCard(
                    child: Column(
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        AdminRetroButton(
                          label: 'Coba Lagi',
                          compact: true,
                          onPressed: _load,
                        ),
                      ],
                    ),
                  )
                else if (visibleCustomers.isEmpty)
                  const AdminCard(
                    child: Center(child: Text('Konsumen tidak ditemukan.')),
                  )
                else
                  ...visibleCustomers.asMap().entries.map((entry) {
                    final customer = entry.value;
                    return MokaStaggerItem(
                      index: entry.key,
                      playKey: _customers,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _CustomerCard(
                          customer: customer,
                          onEdit: () => _showForm(customer: customer),
                          onDelete: () => _deleteCustomer(customer),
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

class _CustomerCard extends StatelessWidget {
  final AdminKonsumen customer;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CustomerCard({
    required this.customer,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) => AdminCard(
    padding: const EdgeInsets.all(16),
    radius: 16,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                customer.nama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AdminColors.mochaDark,
                ),
              ),
            ),
            const SizedBox(width: 8),
            AdminStatusBadge(
              label: customer.username.isEmpty
                  ? 'Kasir POS'
                  : '@${customer.username}',
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          customer.email.isEmpty ? 'Email belum diisi' : customer.email,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(fontSize: 12, color: AdminColors.softBrown),
        ),
        const SizedBox(height: 5),
        Text(
          [
            if (customer.noHp.isNotEmpty) customer.noHp,
            if (customer.kotaNama.isNotEmpty) customer.kotaNama,
          ].join(' · ').ifEmpty('No. HP dan kota belum diisi'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(fontSize: 11, color: AdminColors.softBrown),
        ),
        if (customer.alamat.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            customer.alamat,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              color: AdminColors.softBrown,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AdminRetroButton(
              label: 'Edit',
              compact: true,
              icon: Icons.edit_outlined,
              onPressed: onEdit,
            ),
            const SizedBox(width: 10),
            AdminRetroButton(
              label: 'Hapus',
              compact: true,
              icon: Icons.delete_outline,
              backgroundColor: AdminColors.surface,
              onPressed: onDelete,
            ),
          ],
        ),
      ],
    ),
  );
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

typedef _SaveCustomer = Future<void> Function(AdminJson payload);

class _CustomerFormSheet extends StatefulWidget {
  final AdminKonsumen? customer;
  final List<AdminUserOption> users;
  final _SaveCustomer onSave;

  const _CustomerFormSheet({
    required this.customer,
    required this.users,
    required this.onSave,
  });

  @override
  State<_CustomerFormSheet> createState() => _CustomerFormSheetState();
}

class _CustomerFormSheetState extends State<_CustomerFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;
  late String _selectedUser;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final customer = widget.customer;
    _selectedUser = customer?.userId ?? '';
    _controllers = {
      'nama': TextEditingController(text: customer?.nama ?? ''),
      'email': TextEditingController(text: customer?.email ?? ''),
      'no_hp': TextEditingController(text: customer?.noHp ?? ''),
      'kota_nama': TextEditingController(text: customer?.kotaNama ?? ''),
      'kota_id': TextEditingController(text: customer?.kotaId ?? ''),
      'alamat': TextEditingController(text: customer?.alamat ?? ''),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final payload = <String, dynamic>{
      if (widget.customer != null) 'id': widget.customer!.id,
      'user_id': _selectedUser,
      for (final entry in _controllers.entries)
        entry.key: entry.value.text.trim(),
    };
    setState(() => _isSaving = true);
    try {
      await widget.onSave(payload);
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
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: _controllers[key],
        maxLines: lines,
        keyboardType: key == 'email'
            ? TextInputType.emailAddress
            : key == 'no_hp'
            ? TextInputType.phone
            : TextInputType.text,
        validator: required
            ? (value) =>
                  value == null || value.trim().isEmpty ? 'Wajib diisi' : null
            : null,
        decoration: InputDecoration(
          labelText: label,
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
    final userOptions = widget.users
        .where((user) => user.id.isNotEmpty)
        .toList();
    final validSelectedUser =
        userOptions.any((user) => user.id == _selectedUser)
        ? _selectedUser
        : '';
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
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
                      widget.customer == null
                          ? 'Tambah Konsumen'
                          : 'Edit Konsumen',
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
              _field('nama', 'Nama', required: true),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: validSelectedUser,
                  decoration: const InputDecoration(
                    labelText: 'Akun user (opsional)',
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Tanpa akun user'),
                    ),
                    ...userOptions.map(
                      (user) => DropdownMenuItem(
                        value: user.id,
                        child: Text(
                          user.name.isEmpty ? user.userId : user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _selectedUser = value ?? ''),
                ),
              ),
              _field('email', 'Email'),
              _field('no_hp', 'No HP'),
              _field('kota_nama', 'Kota Nama'),
              _field('kota_id', 'Kota ID'),
              _field('alamat', 'Alamat', lines: 3),
              AdminRetroButton(
                label: 'Simpan Konsumen →',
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
