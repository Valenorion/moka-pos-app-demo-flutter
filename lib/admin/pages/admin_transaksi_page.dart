import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/user_model.dart';
import '../admin_theme.dart';
import '../models/admin_models.dart';
import '../services/admin_service.dart';
import '../../theme/moka_motion.dart';
import '../widgets/admin_components.dart';
import '../../widgets/midtrans_receipt_card.dart';

class AdminTransaksiPage extends StatefulWidget {
  final String? initialSelectedId;
  final ValueChanged<int> onVerificationCountChanged;
  final UserModel? session;

  const AdminTransaksiPage({
    super.key,
    this.initialSelectedId,
    required this.onVerificationCountChanged,
    this.session,
  });

  @override
  State<AdminTransaksiPage> createState() => AdminTransaksiPageState();
}

class AdminTransaksiPageState extends State<AdminTransaksiPage> {
  static const _statuses = [
    'Menunggu Pembayaran',
    'Menunggu Verifikasi',
    'Diproses',
    'Lunas',
    'Selesai',
    'Dibatalkan',
  ];

  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  List<AdminTransaksi> _transactions = [];
  AdminTransaksi? _selected;
  String _statusFilter = 'Semua';
  String _selectedStatus = 'Menunggu Pembayaran';
  String? _requestedId;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isDeleting = false;
  String? _error;

  int get _waitingVerification => _transactions
      .where(
        (transaction) =>
            transaction.status.trim().toLowerCase() == 'menunggu verifikasi',
      )
      .length;

  @override
  void initState() {
    super.initState();
    _requestedId = widget.initialSelectedId;
    _load();
  }

  @override
  void didUpdateWidget(covariant AdminTransaksiPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSelectedId != widget.initialSelectedId &&
        widget.initialSelectedId != null) {
      focusTransaction(widget.initialSelectedId!);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void focusTransaction(String idJual) {
    if (idJual.isEmpty) return;
    _requestedId = idJual;
    final match = _findTransaction(idJual);
    if (match != null && mounted) {
      setState(() {
        _selected = match;
        _selectedStatus = _canonicalStatus(match.status);
      });
      _scrollToTop();
    } else if (!_isLoading) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final transactions = await AdminService.fetchTransaksi();
      if (!mounted) return;
      final requested = _requestedId == null
          ? null
          : _findIn(transactions, _requestedId!);
      final selected =
          requested ??
          _findIn(transactions, _selected?.idJual ?? '') ??
          transactions.cast<AdminTransaksi?>().firstWhere(
            (item) =>
                item?.status.trim().toLowerCase() == 'menunggu verifikasi',
            orElse: () => transactions.isEmpty ? null : transactions.first,
          );
      setState(() {
        _transactions = transactions;
        _selected = selected;
        _selectedStatus = selected == null
            ? _statuses.first
            : _canonicalStatus(selected.status);
        _isLoading = false;
      });
      widget.onVerificationCountChanged(_waitingVerification);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  AdminTransaksi? _findTransaction(String id) => _findIn(_transactions, id);

  AdminTransaksi? _findIn(List<AdminTransaksi> transactions, String id) {
    if (id.isEmpty) return null;
    for (final transaction in transactions) {
      if (transaction.idJual == id) return transaction;
    }
    return null;
  }

  String _canonicalStatus(String status) {
    for (final option in _statuses) {
      if (option.toLowerCase() == status.trim().toLowerCase()) return option;
    }
    final normalized = status.toLowerCase();
    if (normalized.contains('verifikasi')) return 'Menunggu Verifikasi';
    if (normalized.contains('proses')) return 'Diproses';
    if (normalized.contains('lunas')) return 'Lunas';
    if (normalized.contains('selesai')) return 'Selesai';
    if (normalized.contains('batal')) return 'Dibatalkan';
    return 'Menunggu Pembayaran';
  }

  List<AdminTransaksi> get _filteredTransactions {
    final query = _searchController.text.trim().toLowerCase();
    return _transactions.where((transaction) {
      final matchesStatus =
          _statusFilter == 'Semua' ||
          transaction.status.trim().toLowerCase() ==
              _statusFilter.toLowerCase();
      final matchesQuery =
          query.isEmpty ||
          transaction.idJual.toLowerCase().contains(query) ||
          transaction.namaPembeli.toLowerCase().contains(query) ||
          transaction.status.toLowerCase().contains(query);
      return matchesStatus && matchesQuery;
    }).toList();
  }

  Future<void> _saveStatus() async {
    final selected = _selected;
    if (selected == null || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await AdminService.updateTransaksiStatus(
        idJual: selected.idJual,
        status: _selectedStatus,
      );
      if (!mounted) return;
      _showMessage('Status transaksi berhasil diperbarui.');
      await _load();
    } on Exception catch (error) {
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteTransaction(AdminTransaksi transaction) async {
    if (_isDeleting) return;
    final normalizedStatus = transaction.status.trim().toLowerCase();
    var restoreStock = const {
      'menunggu pembayaran',
      'menunggu verifikasi',
      'diproses',
    }.contains(normalizedStatus);
    final confirmed = await showMokaDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AdminColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AdminColors.warmBorder),
          ),
          title: Text(
            'Hapus transaksi?',
            style: GoogleFonts.pixelifySans(
              fontWeight: FontWeight.bold,
              color: AdminColors.mochaDark,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Transaksi ${transaction.idJual} akan dihapus permanen.',
                style: GoogleFonts.dmSans(color: AdminColors.softBrown),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: restoreStock,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AdminColors.mochaDark,
                title: Text(
                  'Kembalikan stok produk',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: AdminColors.mochaDark,
                  ),
                ),
                onChanged: (value) =>
                    setDialogState(() => restoreStock = value ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Hapus Transaksi',
                style: TextStyle(color: AdminColors.criticalForeground),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      final pendingCount = await AdminService.deleteTransaksi(
        idJual: transaction.idJual,
        restoreStock: restoreStock,
      );
      if (!mounted) return;
      final remaining = _transactions
          .where((item) => item.idJual != transaction.idJual)
          .toList();
      final nextSelected = remaining.cast<AdminTransaksi?>().firstWhere(
        (item) => item?.status.trim().toLowerCase() == 'menunggu verifikasi',
        orElse: () => remaining.isEmpty ? null : remaining.first,
      );
      setState(() {
        _transactions = remaining;
        _selected = nextSelected;
        _requestedId = nextSelected?.idJual;
        _selectedStatus = nextSelected == null
            ? _statuses.first
            : _canonicalStatus(nextSelected.status);
      });
      widget.onVerificationCountChanged(pendingCount);
      _showMessage('Transaksi berhasil dihapus.');
    } on Exception catch (error) {
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _selectTransaction(AdminTransaksi transaction) {
    setState(() {
      _selected = transaction;
      _requestedId = transaction.idJual;
      _selectedStatus = _canonicalStatus(transaction.status);
    });
    _scrollToTop();
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showProof(String url, AdminTransaksi transaction) {
    showMokaImageViewer(
      context,
      imageUrl: url,
      title: 'Bukti pembayaran',
      subtitle: transaction.idJual,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AdminColors.mochaDark),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredTransactions;
    final selected = _selected;
    return Column(
      children: [
        AdminTopHeader(
          session: widget.session,
          onRefresh: _load,
          trailing: AdminStatusBadge(
            label: '$_waitingVerification Perlu Verifikasi',
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AdminColors.mochaDark,
            backgroundColor: AdminColors.warmCream,
            onRefresh: _load,
            child: ListView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
              children: [
                const AdminPageTitle(
                  title: 'Transaksi',
                  subtitle: 'Verifikasi pembayaran dan status pesanan.',
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cari ID transaksi atau pembeli',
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
                  ),
                ),
                const SizedBox(height: 10),
                _statusFilters(),
                const SizedBox(height: 14),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(40),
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
                else if (selected == null)
                  const AdminCard(
                    child: Center(child: Text('Belum ada transaksi.')),
                  )
                else ...[
                  _activeVerificationCard(selected),
                  const SizedBox(height: 24),
                  Text(
                    'Daftar Transaksi Lainnya',
                    style: GoogleFonts.pixelifySans(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: AdminColors.mochaDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...filtered
                      .where(
                        (transaction) => transaction.idJual != selected.idJual,
                      )
                      .toList()
                      .asMap()
                      .entries
                      .map((entry) {
                        final transaction = entry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: MokaStaggerItem(
                            index: entry.key,
                            playKey: _statusFilter,
                            child: _TransactionListCard(
                              transaction: transaction,
                              onTap: () => _selectTransaction(transaction),
                            ),
                          ),
                        );
                      }),
                  if (filtered.length <= 1)
                    const AdminCard(
                      child: Center(
                        child: Text(
                          'Tidak ada transaksi lain pada filter ini.',
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusFilters() {
    final filters = [
      'Semua',
      'Menunggu Verifikasi',
      'Menunggu Pembayaran',
      'Diproses',
      'Lunas',
      'Selesai',
      'Dibatalkan',
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final count = filter == 'Menunggu Verifikasi'
              ? ' ($_waitingVerification)'
              : '';
          final selected = _statusFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(
              label: Text('$filter$count'),
              selected: selected,
              onSelected: (_) => setState(() => _statusFilter = filter),
              selectedColor: AdminColors.pastelPink,
              backgroundColor: AdminColors.surface,
              side: BorderSide(
                color: selected
                    ? AdminColors.mochaDark
                    : AdminColors.warmBorder,
              ),
              labelStyle: GoogleFonts.dmSans(
                fontSize: 10,
                color: AdminColors.mochaDark,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _activeVerificationCard(AdminTransaksi transaction) {
    final selectedStatus = _statuses.contains(_selectedStatus)
        ? _selectedStatus
        : _canonicalStatus(transaction.status);
    final hasMidtransReceipt =
        (transaction.midtransOrderId?.trim().isNotEmpty ?? false) ||
        (transaction.midtransTransactionId?.trim().isNotEmpty ?? false);
    return AdminCard(
      padding: const EdgeInsets.all(16),
      radius: 18,
      borderColor: AdminColors.mochaDark,
      borderWidth: 1.5,
      hardShadow: true,
      shadowColor: AdminColors.mochaDark,
      shadowOffset: const Offset(4, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  transaction.idJual,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.pixelifySans(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.mochaDark,
                  ),
                ),
              ),
              AdminStatusBadge(label: transaction.status),
            ],
          ),
          Text(
            formatTanggalIndo(transaction.tanggal),
            style: GoogleFonts.dmSans(
              fontSize: 11,
              color: AdminColors.softBrown,
            ),
          ),
          const Divider(height: 22),
          _infoRow('Pembeli', transaction.namaPembeli),
          _infoRow('No. HP', transaction.noHp),
          _infoRow(
            'Alamat',
            [
              transaction.alamat,
              transaction.kota,
            ].where((part) => part.isNotEmpty).join(', '),
          ),
          _infoRow(
            'Kurir',
            [
              transaction.kurir,
              transaction.paketOngkir,
            ].where((part) => part.isNotEmpty).join(' · '),
          ),
          _infoRow('Pembayaran', transaction.metodeBayar),
          if (!hasMidtransReceipt && transaction.midtransStatus.isNotEmpty)
            _infoRow('Status Midtrans', transaction.midtransStatus),
          if (!hasMidtransReceipt && transaction.midtransPaymentType.isNotEmpty)
            _infoRow('Channel', transaction.midtransPaymentType),
          if (transaction.items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Rincian Item',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AdminColors.mochaDark,
              ),
            ),
            const SizedBox(height: 5),
            ...transaction.items.map(
              (item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.nama} × ${item.qty}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          fontSize: 11,
                          color: AdminColors.softBrown,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatRupiah(item.subtotal),
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        color: AdminColors.mochaDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const Divider(height: 20),
          _moneyRow('Subtotal', transaction.subtotal),
          _moneyRow('PB1 (10%)', transaction.pajak),
          _moneyRow('Ongkir', transaction.ongkir),
          _moneyRow('Grand Total', transaction.totalBayar, strong: true),
          if (hasMidtransReceipt) ...[
            const SizedBox(height: 12),
            MidtransReceiptCard(
              orderId: transaction.midtransOrderId,
              transactionId: transaction.midtransTransactionId,
              status: transaction.midtransStatus,
              paymentType: transaction.midtransPaymentType,
              channel: transaction.midtransChannel,
              vaNumber: transaction.midtransVaNumber,
              totalBayar: transaction.totalBayar,
              settlementTime: transaction.midtransSettlementTime,
            ),
          ] else if (transaction.buktiBayarUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: () => _showProof(transaction.buktiBayarUrl, transaction),
              child: Row(
                children: [
                  const Icon(
                    Icons.image_outlined,
                    size: 18,
                    color: AdminColors.softBrown,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Bukti pembayaran',
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        color: AdminColors.softBrown,
                      ),
                    ),
                  ),
                  Text(
                    'Lihat Penuh',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AdminColors.mochaDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _showProof(transaction.buktiBayarUrl, transaction),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  transaction.buktiBayarUrl,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 90,
                    alignment: Alignment.center,
                    color: AdminColors.surfaceHover,
                    child: const Text('Foto bukti tidak dapat dimuat.'),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: selectedStatus,
            decoration: const InputDecoration(labelText: 'Ubah Status'),
            items: _statuses
                .map(
                  (status) => DropdownMenuItem(
                    value: status,
                    child: Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _selectedStatus = value);
            },
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: AdminRetroButton(
              label: 'Simpan Status →',
              isLoading: _isSaving,
              onPressed: _isSaving || _isDeleting ? null : _saveStatus,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: MokaPressable(
              enabled: !_isDeleting,
              hapticForChild: true,
              child: OutlinedButton.icon(
                onPressed: _isDeleting
                    ? null
                    : () => _deleteTransaction(transaction),
                icon: _isDeleting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline),
                label: Text(_isDeleting ? 'Menghapus...' : 'Hapus Transaksi'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminColors.criticalForeground,
                  backgroundColor: AdminColors.criticalBackground,
                  side: const BorderSide(color: AdminColors.criticalForeground),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 11,
                color: AdminColors.mutedTaupe,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(
                fontSize: 11,
                color: AdminColors.mochaDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _moneyRow(String label, num value, {bool strong = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: strong ? 13 : 11,
                fontWeight: strong ? FontWeight.bold : FontWeight.normal,
                color: AdminColors.softBrown,
              ),
            ),
          ),
          Text(
            formatRupiah(value),
            style: GoogleFonts.dmSans(
              fontSize: strong ? 14 : 11,
              fontWeight: strong ? FontWeight.bold : FontWeight.w600,
              color: AdminColors.mochaDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionListCard extends StatelessWidget {
  final AdminTransaksi transaction;
  final VoidCallback onTap;

  const _TransactionListCard({required this.transaction, required this.onTap});

  @override
  Widget build(BuildContext context) => MokaPressable(
    onTap: onTap,
    child: AdminCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Row(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            color: AdminColors.pastelPink,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.idJual,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.pixelifySans(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AdminColors.mochaDark,
                  ),
                ),
                Text(
                  transaction.namaPembeli,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: AdminColors.softBrown,
                  ),
                ),
                const SizedBox(height: 4),
                AdminStatusBadge(label: transaction.status),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatRupiah(transaction.totalBayar),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.dmSans(
              fontWeight: FontWeight.bold,
              color: AdminColors.mochaDark,
            ),
          ),
        ],
      ),
    ),
  );
}
