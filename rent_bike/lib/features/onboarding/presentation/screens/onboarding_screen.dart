import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/shared_widgets.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  final _pages = const [
    _OnboardingPage(icon: Icons.qr_code_2, title: 'Scan to Ride', subtitle: 'Find a bike, scan the code, and unlock your journey in seconds.', imageUrl: 'https://lh3.googleusercontent.com/aida-public/AB6AXuCBCe0DCq_FlqDdDQJK-eflilCVPbvCfFGhQIfXPnSSVhvZ_dl1iIUS6cVyUvTGO6ojay_YTM1rEbL0x4YbeNjcpFiJTWUMjovPduhPd0IIJk_xigAcXZ8is88WzQANzIkLdZZXM7moJ4EGyb54ZevvX2XCXyKiHIvj4pvNXjxaKmWkHnVcNa5jS0H_StcxsF6wtl0bKxVm6_NchT0i_bWX7TZPFG-HRERb249ZPWPL6VeLN0tXWZPTllokutCeTmrMoS1pCmMX5wDl'),
    _OnboardingPage(icon: Icons.eco, title: 'Earn Points', subtitle: 'Every ride earns GO BIKE points. Redeem them for rewards and discounts.', imageUrl: 'https://lh3.googleusercontent.com/aida-public/AB6AXuAvmk5p3vmMaqUEn8C9LRCxxlbnyq6_ENYShNwhRqaXfKcisI_j2jGVFBylC6Skn95f6Ck5xsuHXG1-Yfu2JXJwuARV-O_w1fzqhJzPq_VAGdODwdqiO6SW9LCyHIDrBQV5D1sF1nJ8ekpUtXQAHcPiVHLR0MxeM3yynTW7uIDhc7chqZdzRoJ5wMLy2HLE6-QV8EwJrUZBMrsUpNWhw-B8exz_J0PmBTkifQhoiAZU9vy_dIXiAGbrDdqr7AG02h7Iu7oauYYvlU8u'),
    _OnboardingPage(icon: Icons.map, title: 'Find Stations', subtitle: 'Locate docking stations near you and plan your route with ease.', imageUrl: 'https://lh3.googleusercontent.com/aida-public/AB6AXuCpBtU3ZCaLERYQpAsk2RFqAi4kM9cswpeeJZWkG0g2AwEW5HPlVkjZb2MR6_YBg4k0_I9RwiwYP77CYSkDsdlBcOny8UY7XU5m339OM_4EXTsL1OlFX6BCB8DhRVYSlO_ChBpjD41GyeGcwo_9H87vSjZWYjzpA8JkHXBW2N1FUBeXDm0KsXaEzbJWr5QWDcQxJpunRFxJxzCPpUAjh4oGGIW-xL5Ku_M61_9zFb8V_FijMK59R-DleyyYO3YM90pwreXOFBjf9Wel'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned(top: -80, right: -80, child: Container(width: 384, height: 384, decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.05), shape: BoxShape.circle))),
          Positioned(top: MediaQuery.of(context).size.height * 0.5, left: -120, child: Container(width: 320, height: 320, decoration: BoxDecoration(color: AppColors.secondary.withOpacity(0.05), shape: BoxShape.circle))),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32).copyWith(top: 60),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('GO BIKE', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.primary)),
                  TextButton(onPressed: () => context.go('/home'), child: const Text('Skip', style: TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w600))),
                ]),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemCount: _pages.length,
                  itemBuilder: (_, i) => _pages[i],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: AppColors.onBackground.withOpacity(0.06), blurRadius: 48, offset: const Offset(0, 24))]),
                  child: Column(
                    children: [
                      Text(_pages[_page].title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.onSurface)),
                      const SizedBox(height: 8),
                      Text(_pages[_page].subtitle, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.onSurfaceVariant, height: 1.5)),
                      const SizedBox(height: 24),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(3, (i) => AnimatedContainer(duration: const Duration(milliseconds: 300), margin: const EdgeInsets.symmetric(horizontal: 4), width: i == _page ? 32 : 8, height: 8, decoration: BoxDecoration(color: i == _page ? AppColors.primaryContainer : AppColors.surfaceContainerHigh, borderRadius: BorderRadius.circular(99))))),
                      const SizedBox(height: 24),
                      GradientButton(text: _page == 2 ? 'Get Started' : 'Next', icon: Icons.arrow_forward, onPressed: () { if (_page < 2) { _controller.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOut); } else { context.go('/home'); } }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String imageUrl;
  const _OnboardingPage({required this.icon, required this.title, required this.subtitle, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(angle: 0.05, child: Container(margin: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(24)))),
          Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: AppColors.onBackground.withOpacity(0.06), blurRadius: 48, offset: const Offset(0, 24))]),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.network(imageUrl, fit: BoxFit.cover, width: double.infinity, height: double.infinity),
            ),
          ),
        ],
      ),
    );
  }
}
