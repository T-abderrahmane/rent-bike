import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/app_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() { _emailCtrl.dispose(); _passCtrl.dispose(); super.dispose(); }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text.trim();
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return;
    }
    final success = await ref.read(authProvider.notifier).login(email, password);
    if (mounted) {
      if (success) {
        context.go('/home');
      } else {
        final error = ref.read(authProvider).error ?? 'Login failed';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: RadialGradient(colors: [Color(0xFFDCFFE7), Colors.white], center: Alignment.topLeft, radius: 1.5)),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.surfaceContainer), boxShadow: [BoxShadow(color: AppColors.onBackground.withAlpha(10), blurRadius: 50, offset: const Offset(0, 20))]),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surfaceContainer, width: 1),
                    ),
                    child: Image.asset('assets/go_bike.png', fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 24),
                  const Text('Welcome back', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.onSurface)),
                  const SizedBox(height: 8),
                  const Text('Ready for your next journey?', style: TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 40),
                  _buildField('Email Address', 'name@example.com', Icons.mail_outline, _emailCtrl),
                  const SizedBox(height: 24),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Expanded(
                        child: Text(
                          'Password',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.onSurfaceVariant),
                        ),
                      ),
                      TextButton(
                        onPressed: () {},
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.secondary),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    TextFormField(controller: _passCtrl, obscureText: true, decoration: InputDecoration(hintText: '••••••••', prefixIcon: const Icon(Icons.lock_outline), filled: true, fillColor: AppColors.surfaceContainerHighest.withAlpha(77), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
                  ]),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity, height: 56,
                    child: ElevatedButton(
                      onPressed: authState.isLoading ? null : _login,
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.warmOrange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)), elevation: 8, shadowColor: AppColors.warmOrange.withAlpha(77)),
                      child: authState.isLoading ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Log In', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Row(children: [Expanded(child: Divider(color: AppColors.outlineVariant.withAlpha(77))), Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('OR CONTINUE WITH', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.outline, letterSpacing: 1.5))), Expanded(child: Divider(color: AppColors.outlineVariant.withAlpha(77)))]),
                  const SizedBox(height: 24),
                  Row(children: [Expanded(child: _socialBtn(Icons.g_mobiledata, 'Google')), const SizedBox(width: 16), Expanded(child: _socialBtn(Icons.facebook, 'Facebook'))]),
                  const SizedBox(height: 32),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 0,
                    runSpacing: 0,
                    children: [
                      const Text(
                        "Don't have an account?",
                        style: TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w500),
                      ),
                      TextButton(
                        onPressed: () => context.push('/register'),
                        child: const Text(
                          'Create an account',
                          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, String hint, IconData icon, TextEditingController ctrl) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.onSurfaceVariant)),
      const SizedBox(height: 8),
      TextFormField(controller: ctrl, decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon), filled: true, fillColor: AppColors.surfaceContainerHighest.withAlpha(77), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
    ]);
  }

  Widget _socialBtn(IconData icon, String label) {
    return OutlinedButton.icon(onPressed: () {}, icon: Icon(icon, size: 22, color: AppColors.onSurface), label: Text(label, style: const TextStyle(color: AppColors.onSurface, fontWeight: FontWeight.bold)), style: OutlinedButton.styleFrom(backgroundColor: AppColors.surfaceContainerLow.withAlpha(128), side: BorderSide(color: AppColors.outlineVariant.withAlpha(51)), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))));
  }
}
