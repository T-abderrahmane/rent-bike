import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/data/models.dart';

class RideActiveScreen extends ConsumerStatefulWidget {
  const RideActiveScreen({super.key});
  @override
  ConsumerState<RideActiveScreen> createState() => _RideActiveScreenState();
}

class _RideActiveScreenState extends ConsumerState<RideActiveScreen> {
  Timer? _timer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    // Poll active rental from API
    ref.listenManual(activeRentalProvider, (_, __) {});
    Future.microtask(() => ref.read(activeRentalProvider.notifier).fetchActive());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _elapsed += const Duration(seconds: 1)));
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  String _fmt(Duration d) => '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  Future<void> _endRide() async {
    final rental = ref.read(activeRentalProvider);
    if (rental == null) return;
    final completed = await ref.read(activeRentalProvider.notifier).endRental(rental.rentalId, rental.startStationId ?? 1);
    if (mounted && completed != null) {
      context.go('/ride-summary');
    }
  }

  @override
  Widget build(BuildContext context) {
    final rental = ref.watch(activeRentalProvider);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1A1A2E), Color(0xFF16213E)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [Container(width: 12, height: 12, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)), const SizedBox(width: 8), const Text('Ride Active', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16))]),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.white.withAlpha(26), borderRadius: BorderRadius.circular(99)), child: Text(rental?.bikeModel ?? 'Loading...', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500))),
                ]),
                const SizedBox(height: 48),
                // Timer
                Text(_fmt(_elapsed), style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -2)),
                Text('duration', style: TextStyle(color: Colors.white.withAlpha(153), fontSize: 16, letterSpacing: 2)),
                const SizedBox(height: 48),
                // Stats
                Row(children: [
                  _stat('Distance', '${(_elapsed.inSeconds * 0.01).toStringAsFixed(1)} km'),
                  const SizedBox(width: 16),
                  _stat('Calories', '${(_elapsed.inSeconds * 0.15).toStringAsFixed(0)} cal'),
                  const SizedBox(width: 16),
                  _stat('CO₂ Saved', '${(_elapsed.inSeconds * 0.005).toStringAsFixed(1)} kg'),
                ]),
                const SizedBox(height: 32),
                Row(children: [
                  _stat('Speed', '12.5 km/h'),
                  const SizedBox(width: 16),
                  _stat('Points Est.', '${(_elapsed.inMinutes * 0.1).toStringAsFixed(1)} pts'),
                ]),
                const Spacer(),
                // End ride button
                Row(children: [
                  Expanded(child: Container(height: 56, decoration: BoxDecoration(color: Colors.white.withAlpha(13), borderRadius: BorderRadius.circular(16)), child: const Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.pause, color: Colors.white), SizedBox(width: 8), Text('Pause', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))])))),
                  const SizedBox(width: 16),
                  Expanded(child: GestureDetector(
                    onTap: _endRide,
                    child: Container(height: 56, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Colors.redAccent, Colors.deepOrange]), borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.red.withAlpha(77), blurRadius: 16, offset: const Offset(0, 8))]),
                      child: const Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.stop_circle, color: Colors.white), SizedBox(width: 8), Text('End Ride', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16))])),
                    ),
                  )),
                ]),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Expanded(child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white.withAlpha(13), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withAlpha(13))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: Colors.white.withAlpha(128), fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
      ]),
    ));
  }
}
