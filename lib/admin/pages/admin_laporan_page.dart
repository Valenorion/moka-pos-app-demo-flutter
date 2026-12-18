import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/api_config.dart';
import '../../models/user_model.dart';
import '../admin_theme.dart';
import '../models/admin_models.dart';
import '../services/admin_service.dart';
import '../../theme/moka_motion.dart';
import '../widgets/admin_components.dart';

class AdminLaporanPage extends StatefulWidget {
  final UserModel? session;

  const AdminLaporanPage({super.key, this.session});

  @override
  State<AdminLaporanPage> createState() => _AdminLaporanPageState();
}

class _AdminLaporanPageState extends State<AdminLaporanPage> {
  static const _reportStatuses = [
    'Lunas & Selesai',
    'Lunas',
    'Selesai',
    'Semua Transaksi',
    'Semua kecuali Dibatalkan',
  ];

  bool _global = true;
  String _status = _reportStatuses.first;
  DateTime _startDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  ).subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  AdminLaporanData? _report;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _dateParam(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final report = await AdminService.fetchLaporan(
        global: _global,
        tanggalAwal: _dateParam(_startDate),
        tanggalAkhir: _dateParam(_endDate),
        status: _status,
      );
      if (!mounted) return;
      setState(() {
        _report = report;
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

  Future<void> _pickDate({required bool start}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: start ? _startDate : _endDate,
      firstDate: DateTime(2018),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AdminColors.mochaDark,
            onPrimary: Colors.white,
            surface: AdminColors.surface,
            onSurface: AdminColors.mochaDark,
          ),
        ),
        child: child!,
      ),
    );
    if (selected == null) return;
    setState(() {
      if (start) {
        _startDate = selected;
        if (_startDate.isAfter(_endDate)) _endDate = _startDate;
      } else {
        _endDate = selected;
        if (_endDate.isBefore(_startDate)) _startDate = _endDate;
      }
    });
  }

  Future<void> _openExport(String rawUrl) async {
    if (rawUrl.trim().isEmpty) {
      _showMessage('Tautan ekspor belum tersedia dari server.');
      return;
    }
    final uri = Uri.tryParse(rawUrl);
    final exportUri = uri == null
        ? null
        : uri.hasScheme
        ? uri
        : Uri.parse('${ApiConfig.baseUrl.replaceFirst(RegExp(r'/$'), '')}/')
              .resolve(rawUrl);
    if (exportUri == null ||
        !await launchUrl(exportUri, mode: LaunchMode.externalApplication)) {
      _showMessage('File ekspor tidak dapat dibuka.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AdminColors.mochaDark),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return Column(
      children: [
        AdminTopHeader(session: widget.session, onRefresh: _load),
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
                  title: 'Laporan',
                  subtitle: 'Rekap omzet dan transaksi MOKA.',
                ),
                const SizedBox(height: 16),
                _filterCard(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AdminRetroButton(
                        label: 'Export Excel',
                        compact: true,
                        icon: Icons.table_view_outlined,
                        backgroundColor: AdminColors.successBackground,
                        foregroundColor: AdminColors.successForeground,
                        shadowColor: AdminColors.mochaDark,
                        onPressed: _isLoading || report == null
                            ? null
                            : () => _openExport(report.exportExcelUrl),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AdminRetroButton(
                        label: 'Export PDF',
                        compact: true,
                        icon: Icons.picture_as_pdf_outlined,
                        backgroundColor: AdminColors.mochaDark,
                        foregroundColor: Colors.white,
                        shadowColor: AdminColors.pastelPink,
                        onPressed: _isLoading || report == null
                            ? null
                            : () => _openExport(report.exportPdfUrl),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(42),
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
                else if (report != null) ...[
                  _summaryGrid(report),
                  const SizedBox(height: 12),
                  AdminCard(
                    color: AdminColors.pastelPink,
                    borderColor: AdminColors.mochaDark,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Grand Total Omzet',
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: AdminColors.mochaDark,
                          ),
                        ),
                        Text(
                          formatRupiah(report.grandTotal),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.pixelifySans(
                            fontSize: 29,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.mochaDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Rekap Transaksi',
                    style: GoogleFonts.pixelifySans(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: AdminColors.mochaDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (report.transaksi.isEmpty)
                    const AdminCard(
                      child: Center(
                        child: Text('Tidak ada transaksi pada filter ini.'),
                      ),
                    )
                  else
                    ...report.transaksi.asMap().entries.map((entry) {
                      final transaction = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: MokaStaggerItem(
                          index: entry.key,
                          playKey: _report,
                          child: AdminCard(
                            padding: const EdgeInsets.all(14),
                            radius: 16,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                        '${transaction.namaPembeli} · '
                                        '${formatTanggalIndo(transaction.tanggal)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.dmSans(
                                          fontSize: 10,
                                          color: AdminColors.softBrown,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    AdminStatusBadge(label: transaction.status),
                                    const SizedBox(height: 5),
                                    Text(
                                      formatRupiah(transaction.totalBayar),
                                      style: GoogleFonts.dmSans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AdminColors.mochaDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _filterCard() => AdminCard(
    padding: const EdgeInsets.all(14),
    radius: 18,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Filter Laporan',
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.bold,
                  color: AdminColors.mochaDark,
                ),
              ),
            ),
            _scopeChip('Global', true),
            const SizedBox(width: 6),
            _scopeChip('Periodik', false),
          ],
        ),
        if (!_global) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _dateButton(
                  label: 'Tanggal Awal',
                  date: _startDate,
                  onTap: () => _pickDate(start: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _dateButton(
                  label: 'Tanggal Akhir',
                  date: _endDate,
                  onTap: () => _pickDate(start: false),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _status,
          decoration: const InputDecoration(labelText: 'Status Transaksi'),
          items: _reportStatuses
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
            if (value != null) setState(() => _status = value);
          },
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: AdminRetroButton(
            label: 'Terapkan',
            compact: true,
            icon: Icons.tune,
            onPressed: _isLoading ? null : _load,
          ),
        ),
      ],
    ),
  );

  Widget _scopeChip(String label, bool isGlobal) {
    final selected = _global == isGlobal;
    return InkWell(
      onTap: () => setState(() => _global = isGlobal),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AdminColors.pastelPink : AdminColors.surface,
          border: Border.all(
            color: selected ? AdminColors.mochaDark : AdminColors.warmBorder,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AdminColors.mochaDark,
          ),
        ),
      ),
    );
  }

  Widget _dateButton({
    required String label,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AdminColors.surface,
          border: Border.all(color: AdminColors.warmBorder),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 9,
                color: AdminColors.mutedTaupe,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: AdminColors.softBrown,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    formatTanggalIndo(_dateParam(date)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AdminColors.mochaDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryGrid(AdminLaporanData report) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        final summaries = [
          ('Jumlah Transaksi', '${report.jumlahTransaksi}'),
          ('Total Subtotal', formatRupiah(report.subtotal)),
          ('Total Pajak PB1', formatRupiah(report.pajak)),
          ('Total Ongkir', formatRupiah(report.ongkir)),
        ];
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: summaries
              .map(
                (entry) => SizedBox(
                  width: width,
                  child: AdminCard(
                    padding: const EdgeInsets.all(13),
                    radius: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.pixelifySans(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.mochaDark,
                          ),
                        ),
                        Text(
                          entry.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            fontSize: 10,
                            color: AdminColors.softBrown,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}
