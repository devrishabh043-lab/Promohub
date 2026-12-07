import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'widgets/state_views.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const PromoHubApp());
}

class PromoHubApp extends StatelessWidget {
  const PromoHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PROMOHUB',
      theme: AppTheme.darkTheme,
      home: StreamBuilder<User?>(
        stream: authService.authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: LoadingStateView(message: 'Initializing PROMOHUB...'),
            );
          }
          if (snapshot.hasError) {
            return Scaffold(
              body: ErrorStateView(
                title: 'Authentication Connection Error',
                details: '${snapshot.error}',
              ),
            );
          }
          final user = snapshot.data;
          if (user == null) {
            return const AuthScreen();
          }
          return MainShell(firebaseUser: user);
        },
      ),
    );
  }
}
