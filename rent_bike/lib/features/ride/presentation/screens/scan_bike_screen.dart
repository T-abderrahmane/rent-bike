import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';

class ScanBikeScreen extends ConsumerStatefulWidget {
  const ScanBikeScreen({super.key});

  @override
  ConsumerState<ScanBikeScreen> createState() => _ScanBikeScreenState();
}

class _ScanBikeScreenState extends ConsumerState<ScanBikeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lineCtrl;
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _lineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _lineCtrl.dispose();
    super.dispose();
  }

  Future<void> _simulateScan(double pointsBalance, bool isVerified) async {
    final activeRental = ref.read(activeRentalProvider);
    if (activeRental != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'You already have an active ride on ${activeRental.bikeModel}. Open the ride screen to continue.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      context.go('/ride-active');
      return;
    }

    if (!isVerified) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verify your ID before starting a ride.'),
          backgroundColor: Colors.orange,
        ),
      );
      context.push('/identity-verification');
      return;
    }

    if (pointsBalance <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You need points to start a ride. Open Wallet to add points.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _scanning = true);
    final result = await ref.read(activeRentalProvider.notifier).startRental(1, 1);
    if (!mounted) return;

    setState(() => _scanning = false);
    if (result.success) {
      context.go('/ride-active');
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.message ?? 'Could not start rental. Check your points and bike availability.',
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final pointsAsync = ref.watch(pointsBalanceProvider);
    final activeRental = ref.watch(activeRentalProvider);
    final isVerified = authState.user?.isVerified ?? false;
    final currentPoints = pointsAsync.when(
      data: (points) => points,
      loading: () => 0.0,
      error: (_, __) => 0.0,
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(child: Container(color: Colors.black87)),
          Center(
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primary, width: 3),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Stack(
                children: [
                  AnimatedBuilder(
                    animation: _lineCtrl,
                    builder: (_, __) => Positioned(
                      top: _lineCtrl.value * 260 + 10,
                      left: 10,
                      right: 10,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              AppColors.primary.withAlpha(179),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 48,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
                ),
                const Text(
                  'Start Ride',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Positioned(
            bottom: 48,
            left: 24,
            right: 24,
            child: Column(
              children: [
                Text(
                  isVerified
                      ? 'No real QR code is needed. Tap Start Ride to begin a demo ride.'
                      : 'Verify your ID first, then add points and start a ride.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withAlpha(179), fontSize: 14),
                ),
                if (activeRental != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.withAlpha(38),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.orangeAccent.withAlpha(70)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.directions_bike, color: Colors.orangeAccent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Active ride in progress',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${activeRental.bikeModel} is already rented. Go to the ride screen to end it before starting another one.',
                                style: TextStyle(color: Colors.white.withAlpha(204), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go('/ride-active'),
                          child: const Text('Open', style: TextStyle(color: Colors.orangeAccent)),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withAlpha(24)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.stacked_line_chart,
                        color: currentPoints > 0 ? Colors.greenAccent : Colors.orangeAccent,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      pointsAsync.when(
                        data: (points) => Text(
                          'Available points: ${points.toStringAsFixed(0)}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                        loading: () => const Text(
                          'Loading points...',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                        error: (_, __) => const Text(
                          'Could not load points',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: activeRental != null || _scanning
                        ? null
                        : () => _simulateScan(currentPoints, isVerified),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Start Ride'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _toolBtn(Icons.flash_on, 'Flash'),
                    const SizedBox(width: 32),
                    GestureDetector(
                      onTap: activeRental != null || _scanning
                          ? null
                          : () => _simulateScan(currentPoints, isVerified),
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary, width: 3),
                        ),
                        child: Center(
                          child: _scanning
                              ? const SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Container(
                                  width: 56,
                                  height: 56,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.qr_code_scanner,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 32),
                    _toolBtn(Icons.nfc, 'NFC'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolBtn(IconData icon, String label) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(26),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: Colors.white.withAlpha(179), fontSize: 12)),
      ],
    );
  }
}