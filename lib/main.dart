import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/wallet_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;

  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (_) {
    // Firebase configuration has not been added yet.
  }

  final store = WalletStore();
  await store.load();

  runApp(
    StudentWalletApp(
      store: store,
      firebaseReady: firebaseReady,
    ),
  );
}

class StudentWalletApp extends StatelessWidget {
  const StudentWalletApp({
    super.key,
    required this.store,
    required this.firebaseReady,
  });

  final WalletStore store;
  final bool firebaseReady;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Wallet AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6254D9),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F7FC),
        cardTheme: const CardThemeData(
          elevation: 1,
          margin: EdgeInsets.only(bottom: 10),
        ),
      ),
      home: firebaseReady
          ? AuthGate(store: store)
          : FirebaseSetupScreen(store: store),
    );
  }
}

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({
    super.key,
    required this.store,
  });

  final WalletStore store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.account_balance_wallet,
                size: 64,
                color: Color(0xFF6254D9),
              ),
              const SizedBox(height: 16),
              const Text(
                'Student Wallet AI',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Firebase is not configured yet. Add your Firebase '
                'Android configuration to enable secure login and OTP. '
                'You can still use the wallet in local mode.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HomeScreen(
                        store: store,
                        localMode: true,
                      ),
                    ),
                  );
                },
                child: const Text('Continue in local mode'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
