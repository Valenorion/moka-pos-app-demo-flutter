import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/moka_theme.dart';
import '../theme/moka_motion.dart';
import 'auth_page.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AkunPage extends StatefulWidget {
  const AkunPage({super.key});

  @override
  State<AkunPage> createState() => _AkunPageState();
}

class _AkunPageState extends State<AkunPage> {
  UserModel? _session;
  bool _isLoadingSession = true;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    final session = await AuthService.getSession();
    if (!mounted) return;
    setState(() {
      _session = session;
      _isLoadingSession = false;
    });
  }

  Future<void> _logout(BuildContext context) async {
    await AuthService.logout();
    if (mounted && context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MokaPageRoute(
          context: context,
          builder: (_) => const AuthPage(),
        ),
        (route) => false,
      );
    }
  }

  Future<void> _showUpdateDialog() async {
    final session = _session ?? await AuthService.getSession();
    if (!mounted) return;
    if (session == null || session.id <= 0) {
      _showSystemMsg(
        context,
        'Sesi akun lama tidak memiliki ID server. Silakan login ulang.',
      );
      return;
    }

    final userIdCtrl = TextEditingController(text: session.userId);
    final nameCtrl = TextEditingController(text: session.name);
    final emailCtrl = TextEditingController(text: session.email);
    final oldPasswordCtrl = TextEditingController();
    final newPasswordCtrl = TextEditingController();
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Update Akun',
            style: GoogleFonts.dmSans(
              fontWeight: FontWeight.bold,
              color: MokaColors.brown,
            ),
          ),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: userIdCtrl,
                    decoration: const InputDecoration(labelText: 'Username'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: oldPasswordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password Lama (opsional)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: newPasswordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password Baru (opsional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: MokaColors.brown,
                foregroundColor: MokaColors.pinkSoft,
              ),
              onPressed: saving
                  ? null
                  : () async {
                      final userId = userIdCtrl.text.trim();
                      if (userId.isEmpty) {
                        _showSystemMsg(context, 'Username tidak boleh kosong.');
                        return;
                      }
                      final oldPassword = oldPasswordCtrl.text;
                      final newPassword = newPasswordCtrl.text;
                      if (newPassword.isNotEmpty && oldPassword.isEmpty) {
                        _showSystemMsg(
                          context,
                          'Isi password lama untuk mengganti password.',
                        );
                        return;
                      }

                      setDialogState(() => saving = true);
                      try {
                        final updated = await AuthService.updateUser(
                          id: session.id,
                          userId: userId == session.userId ? null : userId,
                          name: nameCtrl.text == session.name
                              ? null
                              : nameCtrl.text.trim(),
                          email: emailCtrl.text == session.email
                              ? null
                              : emailCtrl.text.trim(),
                          oldPassword: newPassword.isEmpty ? null : oldPassword,
                          newPassword: newPassword.isEmpty ? null : newPassword,
                        );
                        if (!mounted) return;
                        setState(() => _session = updated);
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                        _showSystemMsg(context, 'Akun berhasil diperbarui.');
                      } on Exception catch (error) {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);
                        }
                        if (mounted) {
                          _showSystemMsg(
                            context,
                            error.toString().replaceFirst('Exception: ', ''),
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: MokaColors.pinkSoft,
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    userIdCtrl.dispose();
    nameCtrl.dispose();
    emailCtrl.dispose();
    oldPasswordCtrl.dispose();
    newPasswordCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 250),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sistem POS',
            style: GoogleFonts.dmSans(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: MokaColors.brown,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pengaturan kasir dan laporan shift harian.',
            style: GoogleFonts.dmSans(color: MokaColors.brownSoft),
          ),
          const SizedBox(height: 24),

          // Kartu Profil Kasir
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MokaColors.pinkSoft,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: MokaColors.pink, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  offset: Offset(0, 4),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  height: 70,
                  width: 70,
                  decoration: BoxDecoration(
                    color: MokaColors.brown,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: MokaColors.white, width: 2),
                  ),
                  child: Center(
                    child: Image.asset('assets/moka.png', width: 40),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KASIR AKTIF',
                        style: GoogleFonts.vt323(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: MokaColors.brownSoft,
                        ),
                      ),
                      Text(
                        _isLoadingSession
                            ? 'Memuat profil...'
                            : (_session?.name.isNotEmpty ?? false)
                            ? _session!.name
                            : _session?.userId ?? 'Kasir',
                        style: GoogleFonts.dmSans(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: MokaColors.brown,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: MokaColors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: MokaColors.pink),
                        ),
                        child: Text(
                          _session == null
                              ? 'ID: sesi belum tersedia'
                              : 'ID: ${_session!.userId} • HAK AKSES ${_session!.hakAkses}',
                          style: GoogleFonts.vt323(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: MokaColors.brown,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          if (!_isLoadingSession && (_session == null || _session!.id <= 0))
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                'Sesi akun belum terhubung ke server. Silakan login ulang '
                'sebelum memperbarui profil.',
                style: GoogleFonts.dmSans(
                  color: MokaColors.brown,
                  fontSize: 13,
                ),
              ),
            ),

          Text(
            'Operasional',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: MokaColors.brownSoft,
            ),
          ),
          const SizedBox(height: 12),

          _HoverableMenuTile(
            icon: Icons.manage_accounts,
            title: 'Update Akun',
            onTap: _showUpdateDialog,
          ),
          _HoverableMenuTile(
            icon: Icons.point_of_sale,
            title: 'Rekap Laci Uang (End of Day)',
            onTap: () =>
                _showSystemMsg(context, 'Merekap total kas laci hari ini...'),
          ),
          _HoverableMenuTile(
            icon: Icons.history,
            title: 'Riwayat Shift & Absensi',
            onTap: () => _showSystemMsg(context, 'Membuka data absen kasir...'),
          ),
          _HoverableMenuTile(
            icon: Icons.print_outlined,
            title: 'Pengaturan Printer Thermal',
            onTap: () => _showSystemMsg(
              context,
              'Mencari printer bluetooth terdekat...',
            ),
          ),

          const Divider(height: 40, color: MokaColors.pinkSoft, thickness: 1.5),

          Text(
            'Sistem & Bantuan',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: MokaColors.brownSoft,
            ),
          ),
          const SizedBox(height: 12),

          _HoverableMenuTile(
            icon: Icons.support_agent,
            title: 'Hubungi Supervisor',
            onTap: () =>
                _showSystemMsg(context, 'Memanggil Supervisor ke station...'),
          ),
          _HoverableMenuTile(
            icon: Icons.cloud_sync,
            title: 'Sinkronisasi Data Menu',
            onTap: () => _showSystemMsg(
              context,
              'Memperbarui katalog harga dari server...',
            ),
          ),

          const SizedBox(height: 16),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: MokaPressable(
              onTap: () => _logout(context),
              child: AnimatedContainer(
                duration: MokaMotion.durationOf(context, MokaMotion.short),
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0F0),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.shade200, width: 1.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.exit_to_app, color: Colors.red),
                    const SizedBox(width: 12),
                    Text(
                      'Tutup Shift (Logout)',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSystemMsg(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: MokaColors.pink),
            const SizedBox(width: 12),
            Expanded(child: Text(msg, style: GoogleFonts.dmSans())),
          ],
        ),
        backgroundColor: MokaColors.brown,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// Widget Custom Interaktif untuk Tile Menu
class _HoverableMenuTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _HoverableMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  State<_HoverableMenuTile> createState() => _HoverableMenuTileState();
}

class _HoverableMenuTileState extends State<_HoverableMenuTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: MokaPressable(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: MokaMotion.durationOf(context, MokaMotion.short),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          transform: Matrix4.translationValues(_isHovered ? 5 : 0, 0, 0),
          decoration: BoxDecoration(
            color: _isHovered ? MokaColors.pinkSoft : MokaColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _isHovered ? MokaColors.pink : MokaColors.pinkSoft,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _isHovered ? MokaColors.white : MokaColors.pinkSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(widget.icon, color: MokaColors.brown),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  widget.title,
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.bold,
                    color: MokaColors.brown,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: _isHovered ? MokaColors.brown : MokaColors.brownSoft,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
