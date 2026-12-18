import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../admin/admin_login_page.dart';
import '../models/user_model.dart';
import 'dashboard_page.dart';
import '../services/auth_service.dart';
import '../theme/moka_motion.dart';

// Warna Bawaan Y2K/MOKA
class LoginColors {
  static const mochaDark = Color(0xFF2D1813);
  static const mocha = Color(0xFF48291F);
  static const mochaMuted = Color(0xFF826C64);
  static const pink = Color(0xFFF4A5B8);
  static const pinkLight = Color(0xFFFFF0F4);
  static const white = Color(0xFFFFFFFF);
  static const line = Color(0xFFE9DFDC);
}

// Komponen Ikon 8-Bit
class PixelIcon7x7 extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;

  const PixelIcon7x7({
    super.key,
    required this.name,
    this.size = 21,
    this.color,
  });

  static const Map<String, List<String>> _patterns = {
    'user': [
      "0011100",
      "0111110",
      "0111110",
      "0011100",
      "0111110",
      "1101011",
      "1100011",
    ],
    'lock': [
      "0011100",
      "0110110",
      "0110110",
      "1111111",
      "1101011",
      "1100011",
      "1111111",
    ],
    'eye': [
      "0000000",
      "0111110",
      "1100011",
      "1101011",
      "0111110",
      "0000000",
      "0000000",
    ],
    'eyeOff': [
      "1000000",
      "0111110",
      "1100111",
      "1101011",
      "1111010",
      "0000001",
      "0000000",
    ],
    'spark': [
      "0001000",
      "0001000",
      "1011101",
      "0111110",
      "1011101",
      "0001000",
      "0001000",
    ],
  };

  @override
  Widget build(BuildContext context) {
    // Memastikan jika dipanggil pattern cup tetap aman, fallback ke spark.
    final pattern = _patterns[name] ?? _patterns['spark']!;
    final pixels = pattern.join("").split("");

    return SizedBox(
      width: size,
      height: size,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
        ),
        itemCount: 49,
        itemBuilder: (context, index) {
          return Container(
            color: pixels[index] == "1"
                ? (color ?? LoginColors.mocha)
                : Colors.transparent,
          );
        },
      ),
    );
  }
}

// Custom Widget Tombol dengan Efek Hover & Press Interaktif
class PixelButton extends StatefulWidget {
  final String text;
  final Color backgroundColor;
  final Color textColor;
  final Color shadowColor;
  final VoidCallback onTap;
  final String? suffixIcon;
  final Widget? leading;
  final bool enabled;
  final bool isLoading;

  const PixelButton({
    super.key,
    required this.text,
    required this.backgroundColor,
    required this.textColor,
    required this.shadowColor,
    required this.onTap,
    this.suffixIcon,
    this.leading,
    this.enabled = true,
    this.isLoading = false,
  });

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !widget.enabled || widget.isLoading,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        cursor: widget.enabled && !widget.isLoading
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: MokaRetroPress(
          onPressed: widget.enabled && !widget.isLoading
              ? widget.onTap
              : null,
          builder: (context, pressed) {
            final double shadowOffset = pressed
                ? 1.0
                : (_isHovered ? 3.0 : 5.0);
            final double translation = 5.0 - shadowOffset;
            return AnimatedContainer(
              duration: MokaMotion.durationOf(context, MokaMotion.micro),
              transform: Matrix4.translationValues(
                translation,
                translation,
                0,
              ),
              height: 55,
              width: double.infinity,
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                border: Border.all(color: LoginColors.mochaDark, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: widget.shadowColor,
                    offset: Offset(shadowOffset, shadowOffset),
                  ),
                ],
              ),
              child: widget.isLoading
                  ? Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: widget.textColor,
                        ),
                      ),
                    )
                  : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.leading != null) ...[
                        widget.leading!,
                        const SizedBox(width: 8),
                      ],
                      Text(
                        widget.text,
                        style: GoogleFonts.pixelifySans(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: widget.textColor,
                        ),
                      ),
                      if (widget.suffixIcon != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          widget.suffixIcon!,
                          style: GoogleFonts.dmSans(
                            fontSize: 20,
                            color: widget.textColor,
                          ),
                        ),
                      ],
                    ],
                  ),
            );
          },
        ),
      ),
    );
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  bool isLoginMode = true;
  bool showPassword = false;
  bool showSuccessMessage = false;
  bool _isLoading = false;
  bool _isGoogleLoading = false;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_isLoading) return;
    if (_userCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID Kasir dan PIN wajib diisi.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (isLoginMode) {
        final user = await AuthService.login(
          userId: _userCtrl.text.trim(),
          password: _passCtrl.text,
          portal: 'kasir',
        );
        await _completeKasirLogin(user);
      } else {
        await AuthService.register(
          userId: _userCtrl.text.trim(),
          name: _nameCtrl.text.trim().isEmpty ? null : _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
          password: _passCtrl.text,
        );
        if (!mounted) return;
        setState(() {
          isLoginMode = true;
          showSuccessMessage = false;
          _passCtrl.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registrasi berhasil. Silakan login.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: LoginColors.mochaDark,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_isLoading || !isLoginMode) return;
    setState(() {
      _isLoading = true;
      _isGoogleLoading = true;
    });
    try {
      final user = await AuthService.loginWithGoogle();
      if (user != null) await _completeKasirLogin(user);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: LoginColors.mochaDark,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isGoogleLoading = false;
        });
      }
    }
  }

  Future<void> _completeKasirLogin(UserModel user) async {
    if (user.hakAkses == 1) {
      await AuthService.clearSession();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun Admin tidak dapat masuk melalui Portal Kasir.'),
          backgroundColor: LoginColors.mochaDark,
        ),
      );
      return;
    }
    await _completeLogin();
  }

  Future<void> _completeLogin() async {
    if (!mounted) return;
    setState(() => showSuccessMessage = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MokaPageRoute(
        context: context,
        builder: (_) => const DashboardPage(),
      ),
    );
  }

  Widget _buildOptionalField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: LoginColors.mocha,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 55,
          decoration: BoxDecoration(
            color: LoginColors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: LoginColors.line),
          ),
          child: Row(
            children: [
              const SizedBox(width: 16),
              const PixelIcon7x7(
                name: 'user',
                size: 21,
                color: LoginColors.mocha,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: LoginColors.mocha,
                  ),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: GoogleFonts.dmSans(
                      color: const Color(0xFFB7A9A4),
                      fontWeight: FontWeight.normal,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LoginColors.white,
      body: SafeArea(
        child: Stack(
          children: [
            // Ornamen Pixel
            Positioned(
              top: 100,
              right: 20,
              child: Container(width: 7, height: 7, color: LoginColors.pink),
            ),
            Positioned(
              bottom: 80,
              left: 15,
              child: Container(width: 7, height: 7, color: LoginColors.mocha),
            ),

            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 27,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 40,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // BRAND HEADER - Menggunakan moka.png
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Image.asset('assets/moka.png', width: 50),
                              RichText(
                                text: TextSpan(
                                  style: GoogleFonts.pixelifySans(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: LoginColors.mocha,
                                    letterSpacing: 1,
                                  ),
                                  children: [
                                    const TextSpan(text: 'MO'),
                                    TextSpan(
                                      text: 'KA',
                                      style: GoogleFonts.pixelifySans(
                                        color: LoginColors.pink,
                                        shadows: [
                                          const Shadow(
                                            color: LoginColors.mocha,
                                            offset: Offset(2, 2),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 35),

                          AnimatedSwitcher(
                            duration: MokaMotion.durationOf(
                              context,
                              MokaMotion.medium,
                            ),
                            switchInCurve: MokaMotion.easeOut,
                            switchOutCurve: MokaMotion.easeIn,
                            transitionBuilder:
                                (Widget child, Animation<double> animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0.04, 0),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                            child: Column(
                              key: ValueKey<bool>(isLoginMode),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const PixelIcon7x7(
                                      name: 'spark',
                                      size: 11,
                                      color: Color(0xFFBD7184),
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      isLoginMode
                                          ? 'SISTEM POS TERMINAL'
                                          : 'TAMBAH STAF BARU',
                                      style: GoogleFonts.pixelifySans(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFFBD7184),
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  isLoginMode
                                      ? 'Kasir\nTerminal'
                                      : 'Daftar\nKredensial',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                    height: 0.93,
                                    letterSpacing: -2.5,
                                    color: LoginColors.mochaDark,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  isLoginMode
                                      ? "Login untuk membuka shift dan memulai pesanan."
                                      : "Daftarkan ID dan PIN baru untuk otorisasi sistem.",
                                  style: GoogleFonts.dmSans(
                                    fontSize: 13,
                                    color: LoginColors.mochaMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 30),

                          Text(
                            'ID Kasir',
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: LoginColors.mocha,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 55,
                            decoration: BoxDecoration(
                              color: LoginColors.white,
                              borderRadius: BorderRadius.circular(17),
                              border: Border.all(color: LoginColors.line),
                            ),
                            child: Row(
                              children: [
                                const SizedBox(width: 16),
                                const PixelIcon7x7(
                                  name: 'user',
                                  size: 21,
                                  color: LoginColors.mocha,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextField(
                                    controller: _userCtrl,
                                    style: GoogleFonts.dmSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: LoginColors.mocha,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Cth: Valen',
                                      hintStyle: GoogleFonts.dmSans(
                                        color: const Color(0xFFB7A9A4),
                                        fontWeight: FontWeight.normal,
                                      ),
                                      border: InputBorder.none,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (!isLoginMode) ...[
                            const SizedBox(height: 16),
                            _buildOptionalField(
                              controller: _nameCtrl,
                              label: 'Nama Lengkap (opsional)',
                              hint: 'Nama kasir',
                            ),
                            const SizedBox(height: 16),
                            _buildOptionalField(
                              controller: _emailCtrl,
                              label: 'Email (opsional)',
                              hint: 'nama@contoh.com',
                              keyboardType: TextInputType.emailAddress,
                            ),
                          ],

                          const SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'PIN Keamanan',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: LoginColors.mocha,
                                ),
                              ),
                              if (isLoginMode)
                                GestureDetector(
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Hubungi Supervisor (Atasan) untuk reset PIN.',
                                        ),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    'Lupa PIN?',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFB76A7D),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 55,
                            decoration: BoxDecoration(
                              color: LoginColors.white,
                              borderRadius: BorderRadius.circular(17),
                              border: Border.all(color: LoginColors.line),
                            ),
                            child: Row(
                              children: [
                                const SizedBox(width: 16),
                                const PixelIcon7x7(
                                  name: 'lock',
                                  size: 21,
                                  color: LoginColors.mocha,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextField(
                                    controller: _passCtrl,
                                    obscureText: !showPassword,
                                    style: GoogleFonts.dmSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: LoginColors.mocha,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Masukkan PIN...',
                                      hintStyle: GoogleFonts.dmSans(
                                        color: const Color(0xFFB7A9A4),
                                        fontWeight: FontWeight.normal,
                                      ),
                                      border: InputBorder.none,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: PixelIcon7x7(
                                    name: showPassword ? 'eyeOff' : 'eye',
                                    size: 19,
                                    color: LoginColors.mochaMuted,
                                  ),
                                  onPressed: () => setState(
                                    () => showPassword = !showPassword,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ),
                          ),

                          if (showSuccessMessage) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Container(
                                  width: 17,
                                  height: 17,
                                  color: const Color(0xFFE8F3E7),
                                  child: const Center(
                                    child: Text(
                                      '✓',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF5E7E5B),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "Akses Diterima. Memuat Sistem POS...",
                                  style: GoogleFonts.dmSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF5E7E5B),
                                  ),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 28),

                          PixelButton(
                            text: isLoginMode
                                ? 'Buka Shift Kasir'
                                : 'Daftarkan Kredensial',
                            suffixIcon: isLoginMode ? '→' : null,
                            backgroundColor: LoginColors.pink,
                            textColor: LoginColors.mochaDark,
                            shadowColor: LoginColors.mochaDark,
                            onTap: _handleSubmit,
                            enabled: !_isLoading,
                            isLoading: _isLoading && !_isGoogleLoading,
                          ),

                          const SizedBox(height: 20),

                          Row(
                            children: [
                              const Expanded(
                                child: Divider(color: LoginColors.line),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  isLoginMode
                                      ? 'ATAU MASUK DENGAN'
                                      : 'SISTEM INTERNAL',
                                  style: GoogleFonts.pixelifySans(
                                    fontSize: 9,
                                    color: const Color(0xFFB2A39E),
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(color: LoginColors.line),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          if (isLoginMode) ...[
                            PixelButton(
                              text: 'Masuk dengan Google',
                              leading: Image.asset(
                                'assets/images/google_logo.png',
                                width: 20,
                                height: 20,
                              ),
                              backgroundColor: LoginColors.white,
                              textColor: LoginColors.mocha,
                              shadowColor: LoginColors.pink,
                              enabled: !_isLoading,
                              isLoading: _isGoogleLoading,
                              onTap: _handleGoogleLogin,
                            ),
                            const SizedBox(height: 20),
                          ],

                          PixelButton(
                            text: isLoginMode
                                ? 'Registrasi Staf Baru'
                                : 'Kembali ke Login',
                            backgroundColor: LoginColors.mocha,
                            textColor: LoginColors.white,
                            shadowColor: LoginColors.pink,
                            enabled: !_isLoading,
                            onTap: () {
                              setState(() {
                                isLoginMode = !isLoginMode;
                                showSuccessMessage = false;
                              });
                            },
                          ),

                          if (isLoginMode)
                            Align(
                              alignment: Alignment.center,
                              child: TextButton(
                                onPressed: _isLoading
                                    ? null
                                    : () {
                                        Navigator.push(
                                          context,
                                          MokaPageRoute(
                                            context: context,
                                            builder: (_) =>
                                                const AdminLoginPage(),
                                          ),
                                        );
                                      },
                                child: Text(
                                  'Portal Admin',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 11,
                                    color: LoginColors.mochaMuted,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ),

                          const Spacer(),

                          Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 4,
                                  height: 4,
                                  color: LoginColors.pink,
                                ),
                                const SizedBox(width: 9),
                                Text(
                                  'MOKA POS System V.2',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 9,
                                    color: const Color(0xFFA99892),
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Container(
                                  width: 4,
                                  height: 4,
                                  color: LoginColors.pink,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
