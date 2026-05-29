import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/app_providers.dart';

class RideSummaryScreen extends ConsumerWidget {
  const RideSummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(rentalHistoryProvider);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: RadialGradient(colors: [Color(0xFFF0FFF4), Colors.white], center: Alignment.center, radius: 1.2)),
        child: SafeArea(
          child: historyAsync.when(
            data: (history) {
              final rental = history.isNotEmpty ? history.first : null;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(children: [
                  const SizedBox(height: 16),
                  Container(width: 80, height: 80, decoration: BoxDecoration(color: AppColors.primaryContainer.withAlpha(26), shape: BoxShape.circle), child: const Icon(Icons.check_circle, color: AppColors.primary, size: 48)),
                  const SizedBox(height: 24),
                  const Text('Ride Complete!', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.onSurface)),
                  const SizedBox(height: 8),
                  Text('Great job on your eco-friendly ride.', style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 16)),
                  const SizedBox(height: 32),

                  // Summary card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withAlpha(13), blurRadius: 30, offset: const Offset(0, 10))]),
                    child: Column(children: [
                      _row('Bike', rental?.bikeModel ?? 'Unknown'),
                      const Divider(height: 32),
                      _row('From', rental?.startStationName ?? '—'),
                      const Divider(height: 32),
                      _row('To', rental?.endStationName ?? '—'),
                      const Divider(height: 32),
                      _row('Duration', '${rental?.durationMinutes ?? 0} min'),
                      const Divider(height: 32),
                      _row('Points Used', '${rental?.pointsDeducted?.toStringAsFixed(1) ?? '0'} pts'),
                    ]),
                  ),
                  const SizedBox(height: 32),

                  // Rating
                  const Text('Rate your ride', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) => Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Icon(Icons.star, color: i < 4 ? AppColors.warmOrange : AppColors.outlineVariant, size: 36)))),
                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity, height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        ref.invalidate(pointsBalanceProvider);
                        ref.invalidate(rentalHistoryProvider);
                        context.go('/home');
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)), elevation: 8),
                      child: const Text('Back to Home', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ]),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w500)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
    ]);
  }
}
