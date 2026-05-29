import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});
  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  bool _agreedTerms = false;
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(colors: [Color(0xFFDCFFE7), Colors.white], center: Alignment.topRight, radius: 1.5),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFB9F6D1)),
                boxShadow: const [BoxShadow(color: Color(0x0F033621), blurRadius: 50, offset: Offset(0, 20))],
              ),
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
                  const Text('Create Account', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.onSurface)),
                  const SizedBox(height: 8),
                  const Text('Start your journey today', style: TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 40),
                  _field('Full Name', 'John Doe', Icons.person_outline),
                  const SizedBox(height: 24),
                  _field('Email Address', 'name@example.com', Icons.mail_outline),
                  const SizedBox(height: 24),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Password', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    TextFormField(
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        hintText: '••••••••', prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, color: AppColors.outlineVariant), onPressed: () => setState(() => _obscure = !_obscure)),
                        filled: true, fillColor: AppColors.surfaceContainerHighest.withAlpha(77),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Checkbox(value: _agreedTerms, onChanged: (v) => setState(() => _agreedTerms = v ?? false), activeColor: AppColors.primary),
                    const Expanded(child: Padding(padding: EdgeInsets.only(top: 12), child: Text('I agree to the Terms of Service and Privacy Policy.', style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant)))),
                  ]),
                  const SizedBox(height: 32),
                  SizedBox(width: double.infinity, height: 56, child: ElevatedButton(onPressed: () => context.go('/home'), style: ElevatedButton.styleFrom(backgroundColor: AppColors.warmOrange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)), elevation: 8), child: const Text('Sign Up', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)))),
                  const SizedBox(height: 32),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('Already have an account?', style: TextStyle(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w500)),
                    TextButton(onPressed: () => context.go('/login'), child: const Text('Log in', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(String label, String hint, IconData icon) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.onSurfaceVariant)),
      const SizedBox(height: 8),
      TextFormField(decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon), filled: true, fillColor: AppColors.surfaceContainerHighest.withAlpha(77), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
    ]);
  }
}
