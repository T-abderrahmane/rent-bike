import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/app_providers.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _agreedTerms = false;
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() { _nameCtrl.dispose(); _emailCtrl.dispose(); _phoneCtrl.dispose(); _passCtrl.dispose(); super.dispose(); }

  Future<void> _register() async {
    if (!_agreedTerms) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please agree to the terms'))); return; }
    if (_nameCtrl.text.isEmpty || _emailCtrl.text.isEmpty || _passCtrl.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill required fields'))); return; }
    if (_passCtrl.text.length < 8) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must be at least 8 characters'))); return; }

    setState(() => _loading = true);
    final success = await ref.read(authProvider.notifier).register(_nameCtrl.text.trim(), _emailCtrl.text.trim(), _passCtrl.text, _phoneCtrl.text.trim());
    if (mounted) {
      setState(() => _loading = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account created! Please log in.'), backgroundColor: Colors.green));
        context.go('/login');
      } else {
        final error = ref.read(authProvider).error ?? 'Registration failed';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: RadialGradient(colors: [Color(0xFFDCFFE7), Colors.white], center: Alignment.topRight, radius: 1.5)),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: Column(
              children: [
                Container(width: 64, height: 64, decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.pedal_bike, color: AppColors.primary, size: 36)),
                const SizedBox(height: 24),
                const Text('GO BIKE', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, color: AppColors.onSurface, letterSpacing: -1)),
                const SizedBox(height: 8),
                const Text('Join the Movement', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: AppColors.onSurfaceVariant)),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.outlineVariant.withAlpha(26)), boxShadow: [BoxShadow(color: AppColors.onBackground.withAlpha(10), blurRadius: 100, offset: const Offset(0, 40))]),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _field('Full Name', 'John Doe', Icons.person_outline, _nameCtrl),
                    const SizedBox(height: 24),
                    _field('Phone Number', '+213 555 000 000', Icons.phone_outlined, _phoneCtrl),
                    const SizedBox(height: 24),
                    _field('Email Address', 'hello@gobike.com', Icons.mail_outline, _emailCtrl),
                    const SizedBox(height: 24),
                    const Text('Password', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    TextFormField(controller: _passCtrl, obscureText: _obscure, decoration: InputDecoration(hintText: '••••••••••••', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off, color: AppColors.outlineVariant), onPressed: () => setState(() => _obscure = !_obscure)), filled: true, fillColor: AppColors.surfaceContainerHighest.withAlpha(77), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
                    const SizedBox(height: 4),
                    Text('Minimum 8 characters', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant.withAlpha(153))),
                    const SizedBox(height: 16),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Checkbox(value: _agreedTerms, onChanged: (v) => setState(() => _agreedTerms = v ?? false), activeColor: AppColors.primary),
                      const Expanded(child: Padding(padding: EdgeInsets.only(top: 12), child: Text('I agree to the Terms of Service and Privacy Policy.', style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant)))),
                    ]),
                    const SizedBox(height: 32),
                    SizedBox(width: double.infinity, height: 60, child: ElevatedButton(
                      onPressed: _loading ? null : _register,
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.warmOrange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)), elevation: 8),
                      child: _loading ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Create Account', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    )),
                  ]),
                ),
                const SizedBox(height: 32),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text('Already part of the community?', style: TextStyle(color: AppColors.onSurfaceVariant)),
                  TextButton(onPressed: () => context.go('/login'), child: const Text('Log in here', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold))),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(String label, String hint, IconData icon, TextEditingController ctrl) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.onSurfaceVariant)),
      const SizedBox(height: 8),
      TextFormField(controller: ctrl, decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon), filled: true, fillColor: AppColors.surfaceContainerHighest.withAlpha(77), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
    ]);
  }
}
