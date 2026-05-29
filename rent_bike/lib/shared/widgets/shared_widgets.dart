import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';

class GradientButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final List<Color>? colors;
  final bool isBusy;

  const GradientButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.colors,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || isBusy;
    return Opacity(
      opacity: disabled ? 0.65 : 1,
      child: Container(
        width: double.infinity,
        height: 60,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors ?? [AppColors.primary, AppColors.primaryContainer],
          ),
          borderRadius: BorderRadius.circular(9999),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: BorderRadius.circular(9999),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isBusy)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                else ...[
                  if (icon != null) ...[
                    Icon(icon, color: Colors.white, size: 24),
                    const SizedBox(width: 12),
                  ],
                  Text(
                    text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppAvatar extends StatelessWidget {
  final String? name;
  final double size;
  final double radius;

  const AppAvatar({
    super.key,
    required this.name,
    this.size = 48,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    final initials = _buildInitials(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.32,
        ),
      ),
    );
  }

  String _buildInitials(String? rawName) {
    final cleaned = (rawName ?? '').trim();
    if (cleaned.isEmpty) return 'CP';
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}

class AppBarShell extends ConsumerWidget implements PreferredSizeWidget {
  const AppBarShell({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final balanceAsync = ref.watch(pointsBalanceProvider);
    final user = authState.user;
    final balanceLabel = balanceAsync.maybeWhen(
      data: (balance) => '${balance.toStringAsFixed(0)} pts',
      orElse: () => user != null ? '${user.pointBalance.toStringAsFixed(0)} pts' : '-- pts',
    );

    return AppBar(
      backgroundColor: AppColors.surface.withOpacity(0.88),
      elevation: 0,
      titleSpacing: 16,
      title: Row(
        children: [
          AppAvatar(name: user?.name, size: 42, radius: 14),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'GO BIKE',
                style: TextStyle(
                  color: Colors.green[700],
                  fontWeight: FontWeight.w900,
                  fontSize: 19,
                ),
              ),
              Text(
                user?.name ?? 'Bike rental',
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer.withOpacity(0.12),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              children: [
                const Icon(Icons.stars, color: AppColors.primaryContainer, size: 16),
                const SizedBox(width: 6),
                Text(
                  balanceLabel,
                  style: TextStyle(
                    color: Colors.green[700],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class BottomNavShell extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BottomNavShell({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 24, top: 12, left: 16, right: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.96),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 30,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _item(0, 'Map', Icons.map),
          _item(1, 'Wallet', Icons.account_balance_wallet),
          _item(2, 'Profile', Icons.person),
        ],
      ),
    );
  }

  Widget _item(int idx, String label, IconData icon) {
    final active = idx == currentIndex;
    return GestureDetector(
      onTap: () => onTap(idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.green[100] : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: active ? Colors.green[800] : Colors.grey[400]),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? Colors.green[800] : Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
