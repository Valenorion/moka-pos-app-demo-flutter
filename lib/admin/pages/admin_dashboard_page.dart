import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/user_model.dart';
import '../admin_theme.dart';
import '../models/admin_models.dart';
import '../services/admin_service.dart';
import '../../theme/moka_motion.dart';
import '../widgets/admin_components.dart';

class AdminDashboardPage extends StatefulWidget {
  final ValueChanged<String> onOpenTransaction;
  final ValueChanged<int> onVerificationCountChanged;
  final UserModel? session;

  const AdminDashboardPage({
    super.key,
    required this.onOpenTransaction,
    required this.onVerificationCountChanged,
    this.session,
  });

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  AdminDashboardData? _data;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final dashboard = await AdminService.fetchDashboard();
      if (!mounted) return;
      setState(() {
        _data = dashboard;
        _isLoading = false;
      });
      widget.onVerificationCountChanged(dashboard.menungguVerifikasi);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Column(
      children: [
        AdminTopHeader(
          session: widget.session,
          onRefresh: _load,
          trailing: const AdminStatusBadge(label: 'POS Aktif'),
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
                  title: 'Ringkasan',
                  subtitle: 'Pantau operasional toko MOKA hari ini.',
                ),
                const SizedBox(height: 18),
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
                  _ErrorCard(message: _error!, onRetry: _load)
                else if (data != null) ...[
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = (constraints.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _KpiCard(
                            width: cardWidth,
                            label: 'Total Produk',
                            value: '${data.totalProduk}',
                            icon: Icons.inventory_2_outlined,
                          ),
                          _KpiCard(
                            width: cardWidth,
                            label: 'Stok Menipis',
                            value: '${data.stokMenipis}',
                            icon: Icons.warning_amber_rounded,
                            warning: true,
                          ),
                          _KpiCard(
                            width: cardWidth,
                            label: 'Konsumen',
                            value: '${data.konsumen}',
                            icon: Icons.people_outline,
                          ),
                          _KpiCard(
                            width: cardWidth,
                            label: 'Transaksi',
                            value: '${data.transaksi}',
                            icon: Icons.receipt_long_outlined,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  AdminCard(
                    padding: const EdgeInsets.all(18),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isNarrow = constraints.maxWidth < 330;
                        final metrics = [
                          _SummaryMetric(
                            label: 'Menunggu Verifikasi',
                            value: '${data.menungguVerifikasi}',
                            badge: '${data.menungguVerifikasi} Perlu Cek',
                            warning: true,
                          ),
                          _SummaryMetric(
                            label: 'Total Omzet',
                            value: formatRupiah(data.totalOmzet),
                          ),
                        ];
                        return isNarrow
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  metrics[0],
                                  const Divider(height: 24),
                                  metrics[1],
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(child: metrics[0]),
                                  Container(
                                    width: 1,
                                    height: 60,
                                    color: AdminColors.warmBorder,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(child: metrics[1]),
                                ],
                              );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Transaksi Terbaru',
                          style: GoogleFonts.pixelifySans(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.mochaDark,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => widget.onOpenTransaction(''),
                        child: const Text('Semua →'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (data.transaksiTerbaru.isEmpty)
                    const AdminCard(
                      child: Text(
                        'Belum ada transaksi terbaru.',
                        style: TextStyle(color: AdminColors.softBrown),
                      ),
                    )
                  else
                    ...data.transaksiTerbaru.take(5).toList().asMap().entries.map(
                          (entry) {
                            final transaction = entry.value;
                            return MokaStaggerItem(
                              index: entry.key,
                              playKey: data.transaksiTerbaru,
                              child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _RecentTransactionCard(
                              transaction: transaction,
                              onDetails: () =>
                                  widget.onOpenTransaction(transaction.idJual),
                            ),
                              ),
                            );
                          },
                        ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => AdminCard(
    child: Column(
      children: [
        const Icon(Icons.cloud_off_outlined, color: AdminColors.softBrown),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        AdminRetroButton(
          label: 'Coba Lagi',
          compact: true,
          onPressed: onRetry,
        ),
      ],
    ),
  );
}

class _KpiCard extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final IconData icon;
  final bool warning;

  const _KpiCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    this.warning = false,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: AdminCard(
      padding: const EdgeInsets.all(14),
      color: warning ? AdminColors.warningBackground : AdminColors.surface,
      borderColor: warning
          ? AdminColors.warningForeground
          : AdminColors.warmBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: warning
                ? AdminColors.warningForeground
                : AdminColors.softBrown,
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.pixelifySans(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: AdminColors.mochaDark,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              color: AdminColors.softBrown,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final String? badge;
  final bool warning;

  const _SummaryMetric({
    required this.label,
    required this.value,
    this.badge,
    this.warning = false,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (badge != null) AdminStatusBadge(label: badge!, stockCritical: false),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.pixelifySans(
          fontSize: warning ? 29 : 22,
          fontWeight: FontWeight.bold,
          color: AdminColors.mochaDark,
        ),
      ),
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.dmSans(fontSize: 11, color: AdminColors.softBrown),
      ),
    ],
  );
}

class _RecentTransactionCard extends StatelessWidget {
  final AdminTransaksi transaction;
  final VoidCallback onDetails;

  const _RecentTransactionCard({
    required this.transaction,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) => AdminCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        const Icon(Icons.receipt_long, color: AdminColors.pastelPink),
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
                transaction.namaPembeli.isEmpty
                    ? formatTanggalIndo(transaction.tanggal)
                    : transaction.namaPembeli,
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
        AdminRetroButton(label: 'Detail', compact: true, onPressed: onDetails),
      ],
    ),
  );
}
