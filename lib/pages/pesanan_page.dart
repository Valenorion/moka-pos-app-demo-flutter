import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/transaksi_model.dart';
import '../services/auth_service.dart';
import '../services/transaksi_service.dart';
import '../theme/moka_theme.dart';
import '../theme/moka_motion.dart';
import '../widgets/midtrans_receipt_card.dart';

String _courierPackageLabel(TransaksiModel transaction) {
  final courier = transaction.kurir.trim();
  final courierKey = _labelKey(courier);
  final packageParts = transaction.paketOngkir
      .split(RegExp(r'\s+[-|/]\s+'))
      .map((part) {
        if (courier.isEmpty) return part.trim();
        final courierPrefix = RegExp(
          '^${RegExp.escape(courier)}(?=\\s|[:/|-]|\$)\\s*[:/|-]?\\s*',
          caseSensitive: false,
        );
        return part.replaceFirst(courierPrefix, '').trim();
      })
      .where((part) => part.isNotEmpty);
  final seenParts = <String>{};
  final uniqueParts = <String>[];
  for (final part in packageParts) {
    final key = _labelKey(part);
    if (key.isNotEmpty && seenParts.add(key)) uniqueParts.add(part);
  }
  final package = uniqueParts.join(' - ');
  if (courier.isEmpty) return package;
  if (package.isEmpty || _labelKey(package) == courierKey) return courier;
  return '$courier / $package';
}

String _labelKey(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

bool _canUploadProof(TransaksiModel transaction) {
  return transaction.metodeBayar.trim().toLowerCase() != 'tunai' &&
      transaction.metodeBayar.trim().toLowerCase() != 'midtrans' &&
      transaction.status.trim().toLowerCase() != 'lunas';
}

class PesananPage extends StatefulWidget {
  const PesananPage({super.key});

  @override
  State<PesananPage> createState() => _PesananPageState();
}

class _PesananPageState extends State<PesananPage> {
  List<TransaksiModel> _history = [];
  final Set<String> _uploadingIds = {};
  final Set<String> _midtransBusyIds = {};
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final session = await AuthService.getSession();
      final transactions = await TransaksiService.fetchHistory(
        userId: session?.id,
      );
      if (!mounted) return;
      setState(() {
        _history = transactions;
        _isLoading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _formatRupiah(double number) {
    return 'Rp ${number.toInt().toString().replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), '.')}';
  }

  bool _isMidtrans(TransaksiModel transaction) =>
      transaction.metodeBayar.trim().toLowerCase() == 'midtrans';

  bool _hasMidtransReceipt(TransaksiModel transaction) =>
      (transaction.midtransOrderId?.trim().isNotEmpty ?? false) ||
      (transaction.midtransTransactionId?.trim().isNotEmpty ?? false);

  bool _isAwaitingMidtrans(TransaksiModel transaction) =>
      _isMidtrans(transaction) &&
      transaction.status.trim().toLowerCase() == 'menunggu pembayaran';

  bool _needsNewSnap(TransaksiModel transaction) {
    final status = transaction.midtransStatus?.trim().toLowerCase() ?? '';
    return status.contains('expire') ||
        status.contains('cancel') ||
        status.contains('deny') ||
        status.contains('fail');
  }

  Future<void> _payMidtrans(TransaksiModel transaction) async {
    final id = transaction.idJual;
    if (_midtransBusyIds.contains(id)) return;
    setState(() => _midtransBusyIds.add(id));
    try {
      var paymentUrl = transaction.paymentUrl?.trim() ?? '';
      if (paymentUrl.isEmpty || _needsNewSnap(transaction)) {
        final snap = await TransaksiService.createMidtransSnap(
          idJual: id,
          forceNew: _needsNewSnap(transaction),
        );
        paymentUrl = snap['paymentUrl'] as String? ?? '';
      }

      final uri = Uri.tryParse(paymentUrl);
      if (uri == null ||
          !uri.hasScheme ||
          !const {'http', 'https'}.contains(uri.scheme.toLowerCase())) {
        throw Exception('Link pembayaran Midtrans tidak valid.');
      }
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        throw Exception('Halaman pembayaran Midtrans tidak dapat dibuka.');
      }
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: MokaColors.brown,
        ),
      );
    } finally {
      if (mounted) setState(() => _midtransBusyIds.remove(id));
    }
  }

  Future<void> _checkMidtransStatus(TransaksiModel transaction) async {
    final id = transaction.idJual;
    if (_midtransBusyIds.contains(id)) return;
    setState(() => _midtransBusyIds.add(id));
    try {
      final result = await TransaksiService.checkMidtransStatus(idJual: id);
      if (!mounted) return;
      setState(() {
        _history = _history
            .map(
              (item) => item.idJual == id
                  ? item.copyWith(
                      midtransStatus: result['midtransStatus'] as String?,
                      midtransPaymentType:
                          result['midtransPaymentType'] as String?,
                      midtransOrderId: result['midtransOrderId'] as String?,
                      midtransTransactionId:
                          result['midtransTransactionId'] as String?,
                      midtransChannel: result['midtransChannel'] as String?,
                      midtransVaNumber: result['midtransVaNumber'] as String?,
                      midtransSettlementTime:
                          result['midtransSettlementTime'] as String?,
                    )
                  : item,
            )
            .toList();
      });
      final message = result['message']?.toString().trim() ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message.isEmpty
                ? 'Status Midtrans: ${result['status'] ?? 'diperbarui'}.'
                : message,
          ),
          backgroundColor: MokaColors.brown,
        ),
      );
      await _loadHistory();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: MokaColors.brown,
        ),
      );
    } finally {
      if (mounted) setState(() => _midtransBusyIds.remove(id));
    }
  }

  Future<void> _uploadProof(TransaksiModel transaction) async {
    if (_uploadingIds.contains(transaction.idJual)) return;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      setState(() => _uploadingIds.add(transaction.idJual));
      await TransaksiService.uploadBuktiBayar(
        idJual: transaction.idJual,
        file: file,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bukti pembayaran berhasil diunggah.'),
          backgroundColor: MokaColors.brown,
        ),
      );
      await _loadHistory();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: MokaColors.brown,
        ),
      );
    } finally {
      if (mounted && _uploadingIds.contains(transaction.idJual)) {
        setState(() => _uploadingIds.remove(transaction.idJual));
      }
    }
  }

  void _showReceiptDialog(TransaksiModel transaction) {
    showMokaDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: const Color(0xFFFAFAFA),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 420,
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'MOKA KASIR',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.vt323(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                Text(
                  'ID Transaksi: ${transaction.idJual}',
                  style: GoogleFonts.vt323(fontSize: 17),
                ),
                Text(
                  'Tanggal: ${transaction.tanggal}',
                  style: GoogleFonts.vt323(fontSize: 16),
                ),
                const Divider(),
                ...transaction.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${item.nmBrg} x${item.qty}',
                            style: GoogleFonts.vt323(fontSize: 17),
                          ),
                        ),
                        Text(
                          _formatRupiah(item.subtotal),
                          style: GoogleFonts.vt323(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                _receiptRow('Nama Pembeli', transaction.namaPembeli),
                _receiptRow('Alamat', transaction.alamatTujuan),
                _receiptRow('Kota', transaction.kotaTujuan),
                _receiptRow('Kurir / Paket', _courierPackageLabel(transaction)),
                _receiptRow('Berat', '${transaction.totalBerat} gram'),
                _receiptRow('Subtotal', _formatRupiah(transaction.subtotal)),
                _receiptRow('PB1 (10%)', _formatRupiah(transaction.pajak)),
                _receiptRow('Ongkir', _formatRupiah(transaction.ongkir)),
                _receiptRow(
                  'Total Bayar',
                  _formatRupiah(transaction.totalBayar),
                ),
                _receiptRow('Metode Bayar', transaction.metodeBayar),
                if (!_hasMidtransReceipt(transaction) &&
                    transaction.midtransStatus?.isNotEmpty == true)
                  _receiptRow('Status Midtrans', transaction.midtransStatus!),
                if (!_hasMidtransReceipt(transaction) &&
                    transaction.midtransPaymentType?.isNotEmpty == true)
                  _receiptRow(
                    'Channel Midtrans',
                    transaction.midtransPaymentType!,
                  ),
                _receiptRow(
                  'Jumlah Bayar',
                  _formatRupiah(transaction.jumlahBayar),
                ),
                _receiptRow('Kembalian', _formatRupiah(transaction.kembalian)),
                _receiptRow('Status', transaction.status),
                const SizedBox(height: 12),
                if (_hasMidtransReceipt(transaction))
                  MidtransReceiptCard(
                    orderId: transaction.midtransOrderId,
                    transactionId: transaction.midtransTransactionId,
                    status: transaction.midtransStatus,
                    paymentType: transaction.midtransPaymentType,
                    channel: transaction.midtransChannel,
                    vaNumber: transaction.midtransVaNumber,
                    totalBayar: transaction.totalBayar,
                    settlementTime: transaction.midtransSettlementTime,
                  )
                else if (transaction.buktiBayarUrl.isNotEmpty)
                  _proofImage(transaction.buktiBayarUrl, height: 190)
                else if (_canUploadProof(transaction))
                  OutlinedButton.icon(
                    onPressed: _uploadingIds.contains(transaction.idJual)
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                            _uploadProof(transaction);
                          },
                    icon: _uploadingIds.contains(transaction.idJual)
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_file),
                    label: const Text('Upload Bukti Bayar'),
                  ),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MokaColors.brown,
                    foregroundColor: MokaColors.pinkSoft,
                  ),
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Tutup Struk'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.dmSans(color: MokaColors.brownSoft)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value.isEmpty ? '-' : value,
              textAlign: TextAlign.end,
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: MokaColors.brown,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _proofImage(String url, {double height = 72}) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => showMokaImageViewer(
          context,
          imageUrl: url,
          title: 'Bukti pembayaran',
        ),
        child: SizedBox(
          width: height,
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  url,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: MokaColors.brown,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: MokaColors.pinkSoft,
                    child: const Icon(
                      Icons.broken_image,
                      color: MokaColors.brownSoft,
                    ),
                  ),
                ),
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.56),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.zoom_in,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: MokaColors.brown,
      backgroundColor: MokaColors.pinkSoft,
      onRefresh: _loadHistory,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 60, 20, 250),
        children: [
          Text(
            'Log Transaksi',
            style: GoogleFonts.dmSans(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: MokaColors.brown,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Seluruh pencatatan transaksi kasir. Ketuk pesanan untuk melihat nota.',
            style: GoogleFonts.dmSans(color: MokaColors.brownSoft),
          ),
          const SizedBox(height: 24),
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: MokaColors.brown),
              ),
            )
          else if (_loadError != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.wifi_off,
                      size: 48,
                      color: MokaColors.brownSoft,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _loadError!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.dmSans(color: MokaColors.brownSoft),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _loadHistory,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: MokaColors.brown,
                        foregroundColor: MokaColors.pinkSoft,
                      ),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          else if (_history.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 50),
                child: Column(
                  children: [
                    const Icon(
                      Icons.receipt_long,
                      size: 80,
                      color: MokaColors.pinkSoft,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Belum ada transaksi tersimpan.',
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        color: MokaColors.brownSoft,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tarik layar ke bawah untuk memuat ulang.',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: MokaColors.brownSoft,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._history.asMap().entries.map((entry) {
              final transaction = entry.value;
              return MokaStaggerItem(
                index: entry.key,
                playKey: _history,
                child: _HoverableHistoryCard(
                  transaction: transaction,
                  displayedTotal: _formatRupiah(transaction.totalBayar),
                  uploading: _uploadingIds.contains(transaction.idJual),
                  midtransBusy: _midtransBusyIds.contains(transaction.idJual),
                  hasMidtransReceipt: _hasMidtransReceipt(transaction),
                  showMidtransActions: _isAwaitingMidtrans(transaction),
                  onTap: () => _showReceiptDialog(transaction),
                  onUpload: () => _uploadProof(transaction),
                  onPayMidtrans: () => _payMidtrans(transaction),
                  onCheckMidtrans: () => _checkMidtransStatus(transaction),
                  proofImageBuilder: _proofImage,
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _HoverableHistoryCard extends StatefulWidget {
  final TransaksiModel transaction;
  final String displayedTotal;
  final bool uploading;
  final bool midtransBusy;
  final bool showMidtransActions;
  final bool hasMidtransReceipt;
  final VoidCallback onTap;
  final VoidCallback onUpload;
  final VoidCallback onPayMidtrans;
  final VoidCallback onCheckMidtrans;
  final Widget Function(String url, {double height}) proofImageBuilder;

  const _HoverableHistoryCard({
    required this.transaction,
    required this.displayedTotal,
    required this.uploading,
    required this.midtransBusy,
    required this.showMidtransActions,
    required this.hasMidtransReceipt,
    required this.onTap,
    required this.onUpload,
    required this.onPayMidtrans,
    required this.onCheckMidtrans,
    required this.proofImageBuilder,
  });

  @override
  State<_HoverableHistoryCard> createState() => _HoverableHistoryCardState();
}

class _HoverableHistoryCardState extends State<_HoverableHistoryCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final transaction = widget.transaction;
    final isPaid = const {
      'lunas',
      'selesai',
    }.contains(transaction.status.trim().toLowerCase());
    final isMidtransPending =
        transaction.metodeBayar.trim().toLowerCase() == 'midtrans' &&
        transaction.status.trim().toLowerCase() == 'menunggu pembayaran';
    final itemSummary = transaction.items
        .map((item) => '${item.nmBrg} x${item.qty}')
        .join(', ');

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: MokaPressable(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: MokaMotion.durationOf(context, MokaMotion.short),
          transform: Matrix4.translationValues(0, _isHovered ? -4 : 0, 0),
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _isHovered ? MokaColors.pinkSoft : MokaColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _isHovered ? MokaColors.brown : MokaColors.pinkSoft,
              width: 1.5,
            ),
            boxShadow: _isHovered
                ? const [
                    BoxShadow(
                      color: Colors.black26,
                      offset: Offset(0, 6),
                      blurRadius: 10,
                    ),
                  ]
                : const [
                    BoxShadow(
                      color: Colors.black12,
                      offset: Offset(0, 2),
                      blurRadius: 5,
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _isHovered ? MokaColors.brown : MokaColors.pink,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.receipt_long,
                      color: _isHovered
                          ? MokaColors.pinkSoft
                          : MokaColors.brown,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.idJual,
                          style: GoogleFonts.vt323(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: MokaColors.brown,
                          ),
                        ),
                        Text(
                          'Tanggal: ${transaction.tanggal}',
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: MokaColors.brownSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isPaid || !isMidtransPending
                          ? const Color(0xFFEDF5EE)
                          : const Color(0xFFFFF4DC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      transaction.status.isEmpty
                          ? 'Tersimpan'
                          : transaction.status,
                      style: GoogleFonts.dmSans(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isPaid || !isMidtransPending
                            ? const Color(0xFF53745A)
                            : const Color(0xFF7A4B00),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Kurir: ${_courierPackageLabel(transaction)}',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: MokaColors.brownSoft,
                ),
              ),
              if (itemSummary.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    itemSummary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: MokaColors.brown,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${transaction.metodeBayar} • ${widget.displayedTotal}',
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: MokaColors.brown,
                      ),
                    ),
                  ),
                  if (!widget.hasMidtransReceipt &&
                      transaction.buktiBayarUrl.isNotEmpty)
                    widget.proofImageBuilder(
                      transaction.buktiBayarUrl,
                      height: 58,
                    ),
                ],
              ),
              if (widget.showMidtransActions) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: widget.midtransBusy
                          ? null
                          : widget.onPayMidtrans,
                      icon: widget.midtransBusy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.open_in_new, size: 18),
                      label: const Text('Bayar Sekarang'),
                    ),
                    OutlinedButton.icon(
                      onPressed: widget.midtransBusy
                          ? null
                          : widget.onCheckMidtrans,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Cek Status'),
                    ),
                  ],
                ),
              ],
              if (transaction.buktiBayarUrl.isEmpty &&
                  _canUploadProof(transaction)) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: widget.uploading ? null : widget.onUpload,
                  icon: widget.uploading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_file),
                  label: const Text('Upload Bukti Bayar'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
