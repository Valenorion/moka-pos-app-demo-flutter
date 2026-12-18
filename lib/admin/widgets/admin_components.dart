import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../pages/auth_page.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../theme/moka_motion.dart';
import '../admin_theme.dart';

String formatRupiah(num value) {
  final wholeValue = value.round().toString();
  final formatted = wholeValue.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => '.',
  );
  return 'Rp $formatted';
}

String formatTanggalIndo(String raw) {
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
}

class AdminRetroButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool compact;
  final bool isLoading;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color shadowColor;

  const AdminRetroButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.compact = false,
    this.isLoading = false,
    this.icon,
    this.backgroundColor = AdminColors.pastelPink,
    this.foregroundColor = AdminColors.mochaDark,
    this.shadowColor = AdminColors.mochaDark,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final shadow = compact ? 2.0 : 4.0;
    return MokaRetroPress(
      onPressed: enabled ? onPressed : null,
      builder: (context, pressed) => Container(
          constraints: BoxConstraints(minHeight: compact ? 38 : 48),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 16,
            vertical: compact ? 7 : 12,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(color: AdminColors.mochaDark, width: 1.5),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                offset: Offset(
                  pressed ? (compact ? 1 : 2) : shadow,
                  pressed ? (compact ? 1 : 2) : shadow,
                ),
                blurRadius: 0,
              ),
            ],
          ),
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foregroundColor,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(
                          icon,
                          size: compact ? 16 : 18,
                          color: foregroundColor,
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.pixelifySans(
                            fontSize: compact ? 13 : 15,
                            fontWeight: FontWeight.bold,
                            color: foregroundColor,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
    );
  }
}

class AdminCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final double radius;
  final bool hardShadow;
  final Offset? shadowOffset;
  final Color? shadowColor;

  const AdminCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AdminColors.surface,
    this.borderColor = AdminColors.warmBorder,
    this.borderWidth = 1,
    this.radius = 20,
    this.hardShadow = false,
    this.shadowOffset,
    this.shadowColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: borderColor, width: borderWidth),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color:
                shadowColor ??
                (hardShadow
                    ? AdminColors.mochaDark
                    : AdminColors.mochaDark.withValues(alpha: 0.04)),
            offset:
                shadowOffset ?? (hardShadow ? const Offset(4, 4) : Offset.zero),
            blurRadius: hardShadow ? 0 : 14,
          ),
        ],
      ),
      child: child,
    );
  }
}

class AdminStatusBadge extends StatelessWidget {
  final String label;
  final bool stockCritical;

  const AdminStatusBadge({
    super.key,
    required this.label,
    this.stockCritical = false,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = label.toLowerCase();
    final Color background;
    final Color foreground;
    if (stockCritical ||
        normalized.contains('dibatalkan') ||
        normalized.contains('kritis')) {
      background = AdminColors.criticalBackground;
      foreground = AdminColors.criticalForeground;
    } else if (normalized.contains('lunas') ||
        normalized.contains('selesai') ||
        normalized.contains('aman')) {
      background = AdminColors.successBackground;
      foreground = AdminColors.successForeground;
    } else if (normalized.contains('diproses')) {
      background = AdminColors.infoBackground;
      foreground = AdminColors.infoForeground;
    } else if (normalized.contains('menunggu') ||
        normalized.contains('perlu') ||
        normalized.contains('tipis')) {
      background = AdminColors.warningBackground;
      foreground = AdminColors.warningForeground;
    } else if (normalized.contains('aktif')) {
      background = AdminColors.successBackground;
      foreground = AdminColors.successForeground;
    } else {
      background = AdminColors.surfaceHover;
      foreground = AdminColors.softBrown;
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 180),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
        ),
      ),
    );
  }
}

enum _AdminProfileAction { account, refresh, logout }

class AdminTopHeader extends StatelessWidget {
  static const bool showRefreshButton = false;

  final Widget? trailing;
  final Future<void> Function()? onRefresh;
  final UserModel? session;

  const AdminTopHeader({
    super.key,
    this.trailing,
    this.onRefresh,
    this.session,
  });

  String get _displayName {
    final name = session?.name.trim() ?? '';
    if (name.isNotEmpty) return name;
    final userId = session?.userId.trim() ?? '';
    return userId.isNotEmpty ? userId : 'Admin';
  }

  String get _accountId {
    final userId = session?.userId.trim() ?? '';
    if (userId.isNotEmpty) return '@$userId';
    final email = session?.email.trim() ?? '';
    return email.isNotEmpty ? email : 'admin';
  }

  String get _initials {
    final parts = _displayName.split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${_firstCharacter(parts.first)}${_firstCharacter(parts.last)}'
          .toUpperCase();
    }
    final name = parts.first;
    return String.fromCharCodes(name.runes.take(2)).toUpperCase();
  }

  String _firstCharacter(String value) =>
      String.fromCharCode(value.runes.first);

  Future<void> _handleProfileAction(
    BuildContext context,
    _AdminProfileAction action,
  ) async {
    switch (action) {
      case _AdminProfileAction.account:
        await showMokaDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AdminColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AdminColors.warmBorder),
            ),
            title: Text(
              'Info Akun',
              style: GoogleFonts.pixelifySans(
                fontWeight: FontWeight.bold,
                color: AdminColors.mochaDark,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _accountInfoRow('Nama', _displayName),
                _accountInfoRow(
                  'Username',
                  session?.userId.isNotEmpty == true
                      ? '@${session!.userId}'
                      : '-',
                ),
                _accountInfoRow(
                  'Email',
                  session?.email.isNotEmpty == true ? session!.email : '-',
                ),
                _accountInfoRow('Role', 'Admin'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
        return;
      case _AdminProfileAction.refresh:
        await onRefresh?.call();
        return;
      case _AdminProfileAction.logout:
        final shouldLogout = await showMokaDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AdminColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AdminColors.warmBorder),
            ),
            title: Text(
              'Keluar dari Admin?',
              style: GoogleFonts.pixelifySans(
                fontWeight: FontWeight.bold,
                color: AdminColors.mochaDark,
              ),
            ),
            content: Text(
              'Anda perlu login kembali untuk membuka Admin Panel.',
              style: GoogleFonts.dmSans(color: AdminColors.softBrown),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Logout',
                  style: TextStyle(color: AdminColors.criticalForeground),
                ),
              ),
            ],
          ),
        );
        if (shouldLogout != true) return;
        await AuthService.logout();
        if (!context.mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MokaPageRoute(
            context: context,
            builder: (_) => const AuthPage(),
          ),
          (route) => false,
        );
    }
  }

  Widget _accountInfoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: AdminColors.softBrown,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AdminColors.mochaDark,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _profileButton(BuildContext context) => SizedBox(
    width: 40,
    height: 40,
    child: Align(
      alignment: Alignment.centerRight,
      child: PopupMenuButton<_AdminProfileAction>(
        tooltip: 'Profil admin',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 220, maxWidth: 280),
        color: AdminColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        offset: const Offset(0, 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AdminColors.warmBorder),
        ),
        onSelected: (action) => _handleProfileAction(context, action),
        itemBuilder: (context) => [
          PopupMenuItem<_AdminProfileAction>(
            enabled: false,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: SizedBox(
              width: 208,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Administrator MOKA',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AdminColors.mochaDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _accountId,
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
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AdminColors.pastelPink,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Admin',
                      style: GoogleFonts.dmSans(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AdminColors.mochaDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const PopupMenuDivider(height: 1),
          PopupMenuItem<_AdminProfileAction>(
            value: _AdminProfileAction.account,
            child: _profileMenuItem(Icons.person_outline, 'Info Akun'),
          ),
          PopupMenuItem<_AdminProfileAction>(
            value: _AdminProfileAction.refresh,
            child: _profileMenuItem(Icons.refresh, 'Refresh Data'),
          ),
          PopupMenuItem<_AdminProfileAction>(
            value: _AdminProfileAction.logout,
            child: _profileMenuItem(
              Icons.logout,
              'Logout',
              color: AdminColors.criticalForeground,
            ),
          ),
        ],
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AdminColors.pastelPink,
            shape: BoxShape.circle,
            border: Border.all(color: AdminColors.mochaDark, width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: AdminColors.mochaDark,
                offset: Offset(2, 2),
                blurRadius: 0,
              ),
            ],
          ),
          child: Text(
            _initials,
            maxLines: 1,
            style: GoogleFonts.pixelifySans(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AdminColors.mochaDark,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _profileMenuItem(IconData icon, String label, {Color? color}) => Row(
    children: [
      Icon(icon, size: 18, color: color ?? AdminColors.mochaDark),
      const SizedBox(width: 10),
      Text(
        label,
        style: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color ?? AdminColors.mochaDark,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: const BoxDecoration(
        color: AdminColors.surface,
        border: Border(bottom: BorderSide(color: AdminColors.warmBorder)),
      ),
      child: Row(
        children: [
          Flexible(
            flex: 2,
            fit: FlexFit.tight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AdminColors.pastelPink,
                    border: Border.all(
                      color: AdminColors.mochaDark,
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: const [
                      BoxShadow(
                        color: AdminColors.mochaDark,
                        offset: Offset(2, 2),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Text(
                    'M',
                    style: GoogleFonts.pixelifySans(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: AdminColors.mochaDark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MOKA',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.pixelifySans(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          height: 1,
                          color: AdminColors.mochaDark,
                        ),
                      ),
                      Text(
                        'ADMIN PANEL',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          fontSize: 9,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.bold,
                          color: AdminColors.softBrown,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Spacer(),
          Flexible(
            flex: 3,
            fit: FlexFit.tight,
            child: Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (showRefreshButton && onRefresh != null)
                    IconButton(
                      tooltip: 'Muat ulang',
                      onPressed: onRefresh,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 36,
                      ),
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.refresh,
                        color: AdminColors.mochaDark,
                      ),
                    ),
                  if (trailing != null) const SizedBox(width: 6),
                  if (trailing != null)
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: trailing!,
                      ),
                    ),
                  const SizedBox(width: 6),
                  _profileButton(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminPageTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const AdminPageTitle({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.pixelifySans(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AdminColors.mochaDark,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: AdminColors.softBrown,
            ),
          ),
      ],
    );
  }
}
