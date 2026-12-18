import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/moka_theme.dart';

class MidtransReceiptCard extends StatelessWidget {
  final String? orderId;
  final String? transactionId;
  final String? status;
  final String? paymentType;
  final String? channel;
  final String? vaNumber;
  final num totalBayar;
  final String? settlementTime;

  const MidtransReceiptCard({
    super.key,
    required this.orderId,
    required this.transactionId,
    required this.status,
    required this.paymentType,
    required this.channel,
    required this.vaNumber,
    required this.totalBayar,
    required this.settlementTime,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = status?.trim().toLowerCase() ?? '';
    final isVerified = const {
      'settlement',
      'capture',
    }.contains(normalizedStatus);
    final isPending = normalizedStatus == 'pending';
    final badgeLabel = isVerified
        ? 'Terverifikasi Otomatis · Midtrans'
        : isPending
        ? 'Menunggu Pembayaran'
        : _statusLabel(normalizedStatus);
    final badgeColor = isVerified
        ? const Color(0xFFEDF5EE)
        : isPending
        ? const Color(0xFFFFF4DC)
        : MokaColors.pinkSoft;
    final badgeTextColor = isVerified
        ? const Color(0xFF53745A)
        : isPending
        ? const Color(0xFF7A4B00)
        : MokaColors.brownSoft;
    final channelLabel = [
      paymentType?.trim() ?? '',
      channel?.trim() ?? '',
    ].where((value) => value.isNotEmpty).toSet().join(' · ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MokaColors.white,
        border: Border.all(color: MokaColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              badgeLabel,
              style: TextStyle(
                color: badgeTextColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (_hasValue(orderId)) _infoRow('Order ID', orderId!.trim()),
          if (_hasValue(transactionId))
            _transactionIdRow(context, transactionId!.trim()),
          if (channelLabel.isNotEmpty)
            _infoRow('Metode / Channel', channelLabel),
          if (_hasValue(vaNumber))
            _infoRow('Nomor VA / Kode Bayar', vaNumber!.trim()),
          _infoRow('Nominal', _formatRupiah(totalBayar)),
          if (_hasValue(settlementTime))
            _infoRow('Waktu Lunas', settlementTime!.trim()),
        ],
      ),
    );
  }

  Widget _transactionIdRow(BuildContext context, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
            width: 132,
            child: Text(
              'Transaction ID',
              style: TextStyle(fontSize: 12, color: MokaColors.brownSoft),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                color: MokaColors.brown,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Salin Transaction ID',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.copy, size: 16, color: MokaColors.brownSoft),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: value));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Transaction ID disalin.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: MokaColors.brownSoft),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                color: MokaColors.brown,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasValue(String? value) => value?.trim().isNotEmpty ?? false;

  String _statusLabel(String status) {
    const labels = {
      'authorize': 'Menunggu Verifikasi · Midtrans',
      'deny': 'Ditolak · Midtrans',
      'cancel': 'Dibatalkan · Midtrans',
      'expire': 'Kedaluwarsa · Midtrans',
      'failure': 'Gagal · Midtrans',
    };
    if (status.isEmpty) return 'Status pembayaran belum tersedia';
    return labels[status] ??
        '${status[0].toUpperCase()}${status.substring(1)} · Midtrans';
  }

  String _formatRupiah(num value) =>
      'Rp ${value.toInt().toString().replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), '.')}';
}
