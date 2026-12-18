import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../theme/moka_motion.dart';
import 'admin_theme.dart';
import 'admin_shell_page.dart';
import 'widgets/admin_components.dart';

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _userController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _userController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_isLoading) return;
    if (_userController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      _showMessage('Username dan password wajib diisi.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = await AuthService.login(
        userId: _userController.text.trim(),
        password: _passwordController.text,
        portal: 'admin',
      );
      if (!mounted) return;
      if (user.hakAkses != 1) {
        await AuthService.clearSession();
        _showMessage('Akun ini bukan akun Admin');
        return;
      }
      Navigator.pushAndRemoveUntil(
        context,
        MokaPageRoute(
          context: context,
          builder: (_) => const AdminShellPage(),
        ),
        (route) => false,
      );
    } on Exception catch (error) {
      if (!mounted) return;
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AdminColors.mochaDark),
    );
  }

  InputDecoration _inputDecoration(
    String hint,
    IconData icon,
  ) => InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.dmSans(color: AdminColors.mutedTaupe),
    prefixIcon: Icon(icon, color: AdminColors.softBrown),
    filled: true,
    fillColor: AdminColors.surface,
    contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AdminColors.warmBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AdminColors.mochaDark, width: 1.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.warmCream,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned(top: 28, left: 24, child: _AdminDots()),
            const Positioned(bottom: 28, right: 24, child: _AdminDots()),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AdminColors.surface,
                      border: Border.all(
                        color: AdminColors.mochaDark,
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: AdminColors.warmBorder,
                          offset: Offset(5, 5),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AdminColors.warningBackground,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'PORTAL ADMIN INTERNAL',
                              style: GoogleFonts.dmSans(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                                color: AdminColors.warningForeground,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Center(
                          child: Container(
                            width: 54,
                            height: 54,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AdminColors.pastelPink,
                              border: Border.all(
                                color: AdminColors.mochaDark,
                                width: 1.5,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'M',
                              style: GoogleFonts.pixelifySans(
                                fontSize: 38,
                                fontWeight: FontWeight.bold,
                                color: AdminColors.mochaDark,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Panel Admin MOKA',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.pixelifySans(
                            fontSize: 27,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.mochaDark,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'Akses internal untuk pengelolaan operasional.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: AdminColors.softBrown,
                          ),
                        ),
                        const SizedBox(height: 26),
                        Text(
                          'Username / Email',
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AdminColors.mochaDark,
                          ),
                        ),
                        const SizedBox(height: 7),
                        TextField(
                          controller: _userController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: _inputDecoration(
                            'Masukkan username atau email',
                            Icons.person_outline,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Password',
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AdminColors.mochaDark,
                          ),
                        ),
                        const SizedBox(height: 7),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          onSubmitted: (_) => _login(),
                          decoration:
                              _inputDecoration(
                                'Masukkan password',
                                Icons.lock_outline,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Tampilkan password'
                                      : 'Sembunyikan password',
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AdminColors.softBrown,
                                  ),
                                ),
                              ),
                        ),
                        const SizedBox(height: 25),
                        SizedBox(
                          width: double.infinity,
                          child: AdminRetroButton(
                            label: 'Masuk Dashboard →',
                            isLoading: _isLoading,
                            onPressed: _isLoading ? null : _login,
                          ),
                        ),
                        const SizedBox(height: 26),
                        Text(
                          'MOKA POS',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.pixelifySans(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.mochaDark,
                          ),
                        ),
                        Text(
                          'Semarang · Staf',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.dmSans(
                            fontSize: 10,
                            color: AdminColors.mutedTaupe,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminDots extends StatelessWidget {
  const _AdminDots();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 35,
      height: 24,
      child: Wrap(
        spacing: 5,
        runSpacing: 5,
        children: List.generate(
          6,
          (index) => Container(
            width: 7,
            height: 7,
            color: index.isEven
                ? AdminColors.pastelPink
                : AdminColors.mochaDark,
          ),
        ),
      ),
    );
  }
}
