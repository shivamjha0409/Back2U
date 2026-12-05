import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'firebase_options.dart'; // created by: flutterfire configure
import 'auth_screen.dart';
import 'home_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const Back2UApp());
}

class Back2UApp extends StatelessWidget {
  const Back2UApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Back2U',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: const Color(0xFF4F46E5), useMaterial3: true),
        darkTheme: ThemeData(
            colorSchemeSeed: const Color(0xFF4F46E5), useMaterial3: true, brightness: Brightness.dark),
        home: StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (c, s) => s.hasData ? const HomeShell() : const AuthScreen(),
        ),
      );
}
