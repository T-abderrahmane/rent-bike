import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class LowBalanceModal extends StatelessWidget {
  final VoidCallback onTopUp;
  final VoidCallback onDismiss;
  const LowBalanceModal({super.key, required this.onTopUp, required this.onDismiss});

  static Future<void> show(BuildContext context, {required VoidCallback onTopUp}) {
    return showDialog(
      context: context,
      barrierColor: AppColors.onSurface.withOpacity(0.2),
      builder: (_) => LowBalanceModal(onTopUp: onTopUp, onDismiss: () => Navigator.of(context).pop()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.85),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.4)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.14), blurRadius: 64, offset: const Offset(0, 32))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Warning icon with glow
            Stack(
              alignment: Alignment.center,
              children: [
                Container(width: 120, height: 120, decoration: BoxDecoration(color: AppColors.warmOrange.withOpacity(0.2), shape: BoxShape.circle)),
                Container(width: 96, height: 96, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)]), child: const Icon(Icons.warning_amber_rounded, color: AppColors.warmOrange, size: 56)),
              ],
            ),
            const SizedBox(height: 32),
            const Text('Low Balance', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.onSurface, letterSpacing: -0.5)),
            const SizedBox(height: 16),
            RichText(textAlign: TextAlign.center, text: TextSpan(style: TextStyle(fontSize: 18, color: AppColors.onSurfaceVariant, height: 1.5), children: [
              const TextSpan(text: 'You need at least '),
              const TextSpan(text: '50 points', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.onSurface)),
              const TextSpan(text: ' to start a ride.'),
            ])),
            const SizedBox(height: 40),
            Container(
              width: double.infinity, height: 60,
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryContainer]), borderRadius: BorderRadius.circular(99), boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 8))]),
              child: Material(color: Colors.transparent, child: InkWell(onTap: onTopUp, borderRadius: BorderRadius.circular(99), child: const Center(child: Text('Top-up Now', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))))),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: onDismiss, child: const Text('Dismiss', style: TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w600, fontSize: 16))),
          ],
        ),
      ),
    );
  }
}
