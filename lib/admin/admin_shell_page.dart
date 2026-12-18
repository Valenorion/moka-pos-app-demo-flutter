import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../theme/moka_motion.dart';
import 'pages/admin_dashboard_page.dart';
import 'pages/admin_konsumen_page.dart';
import 'pages/admin_laporan_page.dart';
import 'pages/admin_produk_page.dart';
import 'pages/admin_transaksi_page.dart';
import 'admin_theme.dart';

class AdminShellPage extends StatefulWidget {
  const AdminShellPage({super.key});

  @override
  State<AdminShellPage> createState() => _AdminShellPageState();
}

class _AdminShellPageState extends State<AdminShellPage> {
  final _transactionKey = GlobalKey<AdminTransaksiPageState>();
  int _selectedIndex = 0;
  int _verificationCount = 0;
  String? _focusedTransactionId;
  UserModel? _adminSession;

  @override
  void initState() {
    super.initState();
    _loadAdminSession();
  }

  Future<void> _loadAdminSession() async {
    final session = await AuthService.getSession();
    if (!mounted) return;
    setState(() => _adminSession = session);
  }

  void _updateVerificationCount(int count) {
    if (!mounted || count == _verificationCount) return;
    setState(() => _verificationCount = count);
  }

  void _openTransaction(String idJual) {
    setState(() {
      _selectedIndex = 3;
      _focusedTransactionId = idJual;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _transactionKey.currentState?.focusTransaction(idJual);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scrollBehavior = ScrollConfiguration.of(context);
    final pages = [
      AdminDashboardPage(
        session: _adminSession,
        onOpenTransaction: _openTransaction,
        onVerificationCountChanged: _updateVerificationCount,
      ),
      AdminProdukPage(session: _adminSession),
      AdminKonsumenPage(session: _adminSession),
      AdminTransaksiPage(
        key: _transactionKey,
        session: _adminSession,
        initialSelectedId: _focusedTransactionId,
        onVerificationCountChanged: _updateVerificationCount,
      ),
      AdminLaporanPage(session: _adminSession),
    ];

    return Scaffold(
      backgroundColor: AdminColors.warmCream,
      body: SafeArea(
        bottom: false,
        child: ScrollConfiguration(
          behavior: scrollBehavior.copyWith(
            dragDevices: {
              ...scrollBehavior.dragDevices,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
            },
          ),
          child: IndexedStack(
            index: _selectedIndex,
            children: [
              for (var index = 0; index < pages.length; index++)
                MokaStaggerItem(
                  index: index == _selectedIndex ? 0 : 7,
                  playKey: _selectedIndex,
                  child: pages[index],
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: const BoxDecoration(
            color: AdminColors.surface,
            border: Border(top: BorderSide(color: AdminColors.warmBorder)),
          ),
          child: Row(
            children: [
              _navigationItem(0, Icons.dashboard_outlined, 'Home'),
              _navigationItem(1, Icons.inventory_2_outlined, 'Produk'),
              _navigationItem(2, Icons.people_outline, 'Konsumen'),
              _navigationItem(
                3,
                Icons.receipt_long_outlined,
                'Transaksi',
                badge: _verificationCount,
              ),
              _navigationItem(4, Icons.bar_chart_outlined, 'Laporan'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navigationItem(
    int index,
    IconData icon,
    String label, {
    int badge = 0,
  }) {
    final selected = _selectedIndex == index;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() => _selectedIndex = index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: selected ? AdminColors.pastelPink : Colors.transparent,
              border: selected
                  ? Border.all(color: AdminColors.mochaDark, width: 1)
                  : null,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    MokaTabTransition(
                      index: selected ? index : index + 10,
                      child: Icon(
                        icon,
                        size: 20,
                        color: selected
                            ? AdminColors.mochaDark
                            : AdminColors.softBrown,
                      ),
                    ),
                    if (badge > 0)
                      Positioned(
                        right: -9,
                        top: -7,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: const BoxDecoration(
                            color: AdminColors.criticalForeground,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            badge > 99 ? '99+' : '$badge',
                            style: GoogleFonts.dmSans(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 9,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    color: selected
                        ? AdminColors.mochaDark
                        : AdminColors.softBrown,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
