import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/shared_widgets.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24).copyWith(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Balance Card
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Color(0xFFE0E5F2), blurRadius: 20, offset: Offset(10, 10)), BoxShadow(color: Colors.white, blurRadius: 20, offset: Offset(-10, -10))]),
              child: Column(children: [
                Text('AVAILABLE BALANCE', style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w600, fontSize: 12, letterSpacing: 1.5)),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  const Text('2,450', style: TextStyle(fontSize: 56, fontWeight: FontWeight.w900, color: AppColors.onSurface, letterSpacing: -2)),
                  const SizedBox(width: 8),
                  Text('pts', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primaryContainer)),
                ]),
                const SizedBox(height: 8),
                Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6), decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(99)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.trending_up, size: 16, color: AppColors.onSurfaceVariant), const SizedBox(width: 4), Text('+120 pts this week', style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant))])),
              ]),
            ),
            const SizedBox(height: 24),

            // Top-up button
            GradientButton(text: 'Top-up Points', icon: Icons.add_circle, onPressed: () {}),
            const SizedBox(height: 24),

            // Bento Grid
            Row(children: [
              Expanded(child: _bentoCard(Icons.smartphone, 'In-App Store', 'Instant digital top-up', AppColors.secondary)),
              const SizedBox(width: 16),
              Expanded(child: _bentoCard(Icons.location_on, 'Sales Points', 'Find physical vendors', AppColors.primary)),
            ]),
            const SizedBox(height: 32),

            // Transaction History
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Activity', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              TextButton(onPressed: () {}, child: Text('See All', style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w600))),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                _txnItem(Icons.payments, 'Points added', 'Today, 10:45 AM', '+500', Colors.green[600]!),
                const SizedBox(height: 4),
                _txnItem(Icons.pedal_bike, 'Ride cost', 'Yesterday, 6:12 PM', '-45', AppColors.onSurface),
                const SizedBox(height: 4),
                _txnItem(Icons.pedal_bike, 'Ride cost', 'Nov 12, 8:30 AM', '-32', AppColors.onSurface),
              ]),
            ),
            const SizedBox(height: 32),

            // Eco impact banner
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: AppColors.inverseSurface, borderRadius: BorderRadius.circular(16)),
              child: Stack(children: [
                Positioned(right: -16, bottom: -16, child: Icon(Icons.eco, size: 120, color: AppColors.primaryFixed.withOpacity(0.2))),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Your Impact', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 4),
                  Text("You've saved 12.4kg of CO2 this month.", style: TextStyle(color: AppColors.surfaceContainerHighest, fontSize: 14)),
                  const SizedBox(height: 16),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(99)), child: const Text('View Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                ]),
              ]),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _bentoCard(IconData icon, String title, String subtitle, Color color) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 28)),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
          ]),
        ]),
      ),
    );
  }

  Widget _txnItem(IconData icon, String title, String time, String amount, Color amountColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4)]),
      child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: amountColor == Colors.green[600] ? Colors.green[50] : Colors.grey[100], shape: BoxShape.circle), child: Icon(icon, color: amountColor == Colors.green[600] ? Colors.green[600] : AppColors.onSurfaceVariant)),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), Text(time, style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant))])),
        Text(amount, style: TextStyle(fontWeight: FontWeight.bold, color: amountColor)),
      ]),
    );
  }
}
