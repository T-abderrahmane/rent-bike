import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' show Distance, LengthUnit;
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/shared_widgets.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/data/models.dart';

class HomeTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void setTab(int index) => state = index;
}

final homeTabProvider = NotifierProvider<HomeTabNotifier, int>(
  HomeTabNotifier.new,
);

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  @override
  void initState() {
    super.initState();
    // Load user profile on entry
    Future.microtask(() => ref.read(authProvider.notifier).loadProfile());
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(homeTabProvider);
    return Scaffold(
      appBar: const AppBarShell(),
      body: IndexedStack(
        index: tab,
        children: const [_HomeMapTab(), _WalletTab(), _ProfileTab()],
      ),
      bottomNavigationBar: BottomNavShell(
        currentIndex: tab,
        onTap: (i) => ref.read(homeTabProvider.notifier).setTab(i),
      ),
    );
  }
}

// ─────────────── HOME MAP TAB ───────────────
class _HomeMapTab extends ConsumerStatefulWidget {
  const _HomeMapTab();
  @override
  ConsumerState<_HomeMapTab> createState() => _HomeMapTabState();
}

class _HomeMapTabState extends ConsumerState<_HomeMapTab> {
  final MapController _mapController = MapController();
  LatLng? _userLocation;

  Future<void> _locateUser() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition();
      setState(() {
        _userLocation = LatLng(pos.latitude, pos.longitude);
      });
      _mapController.move(_userLocation!, 14);
      final stations = await ref.read(stationRepoProvider).getAllStations();
      final nearest = stations.reduce((a, b) {
        final da = Distance().as(LengthUnit.Meter, LatLng(a.latitude, a.longitude), _userLocation!);
        final db = Distance().as(LengthUnit.Meter, LatLng(b.latitude, b.longitude), _userLocation!);
        return da < db ? a : b;
      });
      if (nearest != null) {
        final dist = Distance().as(LengthUnit.Meter, LatLng(nearest.latitude, nearest.longitude), _userLocation!);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Nearest station: ${nearest.name} (${(dist/1000).toStringAsFixed(2)} km)')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Location error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final stationsAsync = ref.watch(stationsProvider);
    final salesPointsAsync = ref.watch(salesPointsProvider);
    final stations = stationsAsync.maybeWhen(data: (value) => value, orElse: () => const <StationModel>[]);
    final salesPoints = salesPointsAsync.maybeWhen(data: (value) => value, orElse: () => const <SalesPointModel>[]);
    return Stack(
      children: [
        Positioned.fill(
          child: FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(36.75, 3.05),
              initialZoom: 11.5,
              interactionOptions: InteractionOptions(flags: InteractiveFlag.all),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.rent_bike',
              ),
              MarkerLayer(
                markers: [
                  ...salesPoints.asMap().entries.map(
                    (entry) {
                      final point = entry.value;
                      return Marker(
                        point: _offsetPoint(point.latitude, point.longitude, entry.key, -1),
                        width: 90,
                        height: 90,
                        child: _LocationMarker(
                          label: 'Vend',
                          active: point.isActive,
                          icon: Icons.storefront,
                          color: AppColors.secondary,
                        ),
                      );
                    },
                  ),
                  ...stations.asMap().entries.map(
                    (entry) {
                      final station = entry.value;
                      return Marker(
                        point: _offsetPoint(station.latitude, station.longitude, entry.key, 1),
                        width: 96,
                        height: 96,
                        child: _LocationMarker(
                          label: station.name,
                          active: station.availableBikes > 0,
                          icon: Icons.ev_station,
                          color: AppColors.primary,
                        ),
                      );
                    },
                  ),
                  if (_userLocation != null)
                    Marker(
                      point: _userLocation!,
                      width: 64,
                      height: 64,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                            child: const Icon(Icons.person_pin_circle, color: Colors.white, size: 28),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              if (stationsAsync.isLoading || salesPointsAsync.isLoading)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(minHeight: 2),
                ),
            ],
          ),
        ),

        // Search bar
        Positioned(
          top: 16,
          left: 24,
          right: 24,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(230),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 20),
              ],
            ),
            child: Row(
              children: [
                Icon(Icons.search, color: AppColors.outline),
                const SizedBox(width: 12),
                Text(
                  'Search for stations...',
                  style: TextStyle(
                    color: AppColors.outline,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bottom card
        Positioned(
          bottom: 16,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(20),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: stationsAsync.when(
              data: (stations) {
                final salesPoints = salesPointsAsync.maybeWhen(
                  data: (points) => points,
                  orElse: () => const <SalesPointModel>[],
                );
                final totalBikes = stations.fold<int>(
                  0,
                  (sum, s) => sum + s.availableBikes,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Nearby Bikes',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${stations.length} stations found',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer.withAlpha(26),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.stars,
                                color: AppColors.primaryContainer,
                                size: 20,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '75 pts/ride',
                                style: TextStyle(
                                  color: Colors.green[600],
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _miniStat(Icons.pedal_bike, '$totalBikes', 'Available'),
                        const SizedBox(width: 12),
                        _miniStat(
                          Icons.ev_station,
                          '${stations.length}',
                          'Stations',
                        ),
                        const SizedBox(width: 12),
                        _miniStat(Icons.storefront, '${salesPoints.length}', 'Vendors'),
                      ],
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () => context.push('/scan'),
                      child: Container(
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.primaryContainer,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(99),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withAlpha(51),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.qr_code_scanner,
                              color: Colors.white,
                              size: 22,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Scan to Ride',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (e, _) => Text('Could not load stations: $e'),
            ),
          ),
        ),

        // Locate button
        Positioned(
          right: 18,
          bottom: 120,
          child: FloatingActionButton(
            backgroundColor: AppColors.primary,
            onPressed: _locateUser,
            child: const Icon(Icons.my_location),
          ),
        ),
      ],
    );
  }

  static Widget _miniStat(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: AppColors.onSurface,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationMarker extends StatelessWidget {
  final String label;
  final bool active;
  final IconData icon;
  final Color color;

  const _LocationMarker({
    required this.label,
    required this.active,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(color: color.withAlpha(80), blurRadius: 12, offset: const Offset(0, 6)),
            ],
          ),
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 3),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: active ? color : Colors.grey,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(26), blurRadius: 10)],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ],
    );
  }
}

LatLng _offsetPoint(double latitude, double longitude, int index, int direction) {
  const delta = 0.0015;
  final step = (index % 3) * delta;
  return LatLng(latitude + (step * direction), longitude + (step * -direction));
}

// ─────────────── WALLET TAB ───────────────
class _WalletTab extends ConsumerWidget {
  const _WalletTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balanceAsync = ref.watch(pointsBalanceProvider);
    final txnAsync = ref.watch(pointTransactionsProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24).copyWith(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Balance card
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFFE0E5F2),
                  blurRadius: 20,
                  offset: Offset(10, 10),
                ),
                BoxShadow(
                  color: Colors.white,
                  blurRadius: 20,
                  offset: Offset(-10, -10),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  'AVAILABLE BALANCE',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                balanceAsync.when(
                  data: (balance) => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${balance.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                          color: AppColors.onSurface,
                          letterSpacing: -2,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'pts',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryContainer,
                        ),
                      ),
                    ],
                  ),
                  loading: () => const CircularProgressIndicator(),
                  error: (_, __) => const Text(
                    '—',
                    style: TextStyle(fontSize: 56, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          GradientButton(
            text: 'Top-up Points',
            icon: Icons.add_circle,
            onPressed: () => _showTopup(context, ref),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _bentoCard(
                  Icons.smartphone,
                  'In-App Store',
                  'Instant digital top-up',
                  AppColors.secondary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _bentoCard(
                  Icons.location_on,
                  'Sales Points',
                  'Find physical vendors',
                  AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Activity',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {},
                child: Text(
                  'See All',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: txnAsync.when(
              data: (txns) => txns.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No transactions yet',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : Column(
                      children: txns
                          .take(5)
                          .map(
                            (t) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: _txnTile(t),
                            ),
                          )
                          .toList(),
                    ),
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (_, __) => const Text('Could not load transactions'),
            ),
          ),
          const SizedBox(height: 32),
          // Eco impact
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.inverseSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -16,
                  bottom: -16,
                  child: Icon(
                    Icons.eco,
                    size: 120,
                    color: AppColors.primaryFixed.withAlpha(51),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your Impact',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "You've saved 12.4kg of CO2 this month.",
                      style: TextStyle(
                        color: AppColors.surfaceContainerHighest,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Text(
                        'View Details',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  void _showTopup(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Add Points'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _choiceCard(
              icon: Icons.credit_card,
              title: 'CIB Algeria',
              subtitle: 'Coming soon',
              enabled: false,
              onTap: null,
            ),
            const SizedBox(height: 12),
            _choiceCard(
              icon: Icons.storefront,
              title: 'Points de vente',
              subtitle: 'Open the map and pick a vendor',
              enabled: true,
              onTap: () {
                Navigator.pop(ctx);
                _showSalesPointsMap(context, ref);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showSalesPointsMap(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.7,
          maxChildSize: 0.97,
          builder: (_, controller) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: ListView(
                  controller: controller,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Points de vente',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 280,
                      child: stationsProviderOf(ref).when(
                        data: (stations) => salesPointsProviderOf(ref).when(
                          data: (salesPoints) => ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: FlutterMap(
                              options: const MapOptions(
                                initialCenter: LatLng(36.75, 3.05),
                                initialZoom: 11.5,
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                  userAgentPackageName: 'com.example.rent_bike',
                                ),
                                MarkerLayer(
                                  markers: [
                                    ...stations.map(
                                      (station) => Marker(
                                        point: LatLng(station.latitude, station.longitude),
                                        width: 70,
                                        height: 70,
                                        child: _LocationMarker(
                                          label: station.availableBikes.toString(),
                                          active: station.availableBikes > 0,
                                          icon: Icons.ev_station,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                    ...salesPoints.map(
                                      (point) => Marker(
                                        point: LatLng(point.latitude, point.longitude),
                                        width: 70,
                                        height: 70,
                                        child: _LocationMarker(
                                          label: 'Vend',
                                          active: point.isActive,
                                          icon: Icons.storefront,
                                          color: AppColors.secondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (_, __) => const Center(child: Text('Could not load vendors')),
                        ),
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (_, __) => const Center(child: Text('Could not load stations')),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Choose a vendor from the map, then complete your top-up in person.',
                      style: TextStyle(color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    salesPointsProviderOf(ref).when(
                      data: (salesPoints) => Column(
                        children: salesPoints
                            .map(
                              (point) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: AppColors.secondary.withAlpha(26),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.storefront, color: AppColors.secondary),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(point.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                            Text(point.address ?? 'Vendor location', style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12)),
                                          ],
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: point.isActive ? () => Navigator.pop(sheetContext) : null,
                                        child: const Text('Select'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  AsyncValue<List<StationModel>> stationsProviderOf(WidgetRef ref) => ref.watch(stationsProvider);

  AsyncValue<List<SalesPointModel>> salesPointsProviderOf(WidgetRef ref) => ref.watch(salesPointsProvider);

  Widget _choiceCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool enabled,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: enabled ? AppColors.surfaceContainerLow : AppColors.surfaceContainerHighest.withAlpha(140),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: enabled ? AppColors.primary.withAlpha(26) : Colors.grey.withAlpha(40)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: enabled ? AppColors.primary.withAlpha(26) : Colors.grey.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: enabled ? AppColors.primary : Colors.grey),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12)),
                ],
              ),
            ),
            if (!enabled)
              const Text('Coming soon', style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _txnTile(PointTransactionModel t) {
    final dateLabel = t.transactionDate == null
        ? 'Unknown date'
        : '${t.transactionDate!.year}-${t.transactionDate!.month.toString().padLeft(2, '0')}-${t.transactionDate!.day.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.green[50],
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.payments, color: Colors.green[600]),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Points added',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  dateLabel,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '+${t.pointsAdded.toStringAsFixed(0)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.green[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bentoCard(IconData icon, String title, String sub, Color color) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withAlpha(26),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sub,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────── PROFILE TAB ───────────────
class _ProfileTab extends ConsumerWidget {
  const _ProfileTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final historyAsync = ref.watch(rentalHistoryProvider);
    final isVerified = user?.isVerified ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24).copyWith(top: 16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isVerified
                  ? Colors.green.withAlpha(18)
                  : Colors.orange.withAlpha(22),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isVerified
                    ? Colors.green.withAlpha(50)
                    : Colors.orange.withAlpha(70),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isVerified ? Icons.verified : Icons.badge_outlined,
                  color: isVerified ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isVerified
                            ? 'Identity verified'
                            : 'Verify your identity',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isVerified
                            ? 'Your account is approved and you can rent bikes.'
                            : 'Upload your ID so the admin can review and approve your account.',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                      if (!isVerified && user?.verificationReason != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Review note: ${user!.verificationReason!}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!isVerified)
                  TextButton.icon(
                    onPressed: () => context.push('/identity-verification'),
                    icon: const Icon(Icons.badge_outlined),
                    label: const Text('Verify now'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        color: AppColors.surfaceContainerHighest,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(26),
                            blurRadius: 20,
                          ),
                        ],
                        border: Border.all(color: Colors.white, width: 4),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          color: AppColors.primaryContainer.withAlpha(20),
                          padding: const EdgeInsets.all(14),
                          child: Image.asset('assets/go_bike.png', fit: BoxFit.contain),
                        ),
                      ),
                    ),
                    if (user?.isVerified ?? false)
                      Positioned(
                        bottom: -4,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: AppColors.secondary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.verified,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  user?.name ?? 'Loading...',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? '',
                  style: TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.eco, size: 18, color: Colors.white),
                      SizedBox(width: 6),
                      Text(
                        'Eco Hero',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'BALANCE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[500],
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${user?.pointBalance.toStringAsFixed(0) ?? '—'} pts',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Colors.green[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOTAL RIDES',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[500],
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            historyAsync.when(
                              data: (h) => Text(
                                '${h.length}',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.secondary,
                                ),
                              ),
                              loading: () => const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              error: (_, __) => Text(
                                '—',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                'ACCOUNT SETTINGS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[400],
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => context.push('/ride-history'),
                  child: _menu(
                    Icons.history,
                    'Ride History',
                    'View your past eco-journeys',
                    Colors.green,
                  ),
                ),
                _menu(
                  Icons.payments,
                  'Payment Settings',
                  'Currently: Time-based billing',
                  Colors.blue,
                ),
                _menu(
                  Icons.help_center,
                  'Help & Support',
                  '24/7 Assistance & Guides',
                  Colors.grey,
                ),
                _menu(
                  Icons.group_add,
                  'Invite Friends',
                  'Get 500 points per referral',
                  Colors.purple,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              child: const Text(
                'Sign Out',
                style: TextStyle(
                  color: AppColors.tertiary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _menu(IconData icon, String title, String sub, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withAlpha(26),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    sub,
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey[300]),
          ],
        ),
      ),
    );
  }
}
