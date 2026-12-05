import 'package:material_ui/material_ui.dart';
import 'services.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthState();
}

class _AuthState extends State<AuthScreen> {
  bool signup = false, busy = false;
  final name = TextEditingController(), email = TextEditingController();
  final pw = TextEditingController(), dept = TextEditingController();

  Future<void> submit() async {
    setState(() => busy = true);
    try {
      if (signup) {
        await signUp(name.text.trim(), email.text.trim(), pw.text, dept.text.trim());
      } else {
        await login(email.text.trim(), pw.text);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const SizedBox(height: 40),
            const Text('🔎', textAlign: TextAlign.center, style: TextStyle(fontSize: 54)),
            Text('Back2U', textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
            const Text('Lost something on campus? Find it here.', textAlign: TextAlign.center),
            const SizedBox(height: 28),
            if (signup) ...[
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Full name', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: dept, decoration: const InputDecoration(labelText: 'Department', border: OutlineInputBorder())),
              const SizedBox(height: 12),
            ],
            TextField(controller: email, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'College email', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: pw, obscureText: true,
                decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
            const SizedBox(height: 18),
            FilledButton(onPressed: busy ? null : submit, child: Text(signup ? 'Create account' : 'Log in')),
            TextButton(
                onPressed: () => setState(() => signup = !signup),
                child: Text(signup ? 'Have an account? Log in' : 'New here? Create account')),
          ]),
        ),
      );
}
