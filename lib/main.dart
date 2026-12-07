import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'pages/auth_pages.dart';
import 'pages/customer_shell.dart';
import 'theme.dart';

/// Project demo: id berawalan "demo-" membuat SDK hanya mau bicara dengan
/// Firebase Emulator Suite, tanpa perlu login akun Firebase sungguhan.
const String kProjectId = 'demo-rak';

/// Alamat emulator mengikuti alamat halaman web dibuka, sehingga aplikasi tetap
/// jalan baik di localhost maupun lewat IP LAN saat diakses dari HP.
/// Bisa dipaksa lewat --dart-define=EMULATOR_HOST=192.168.1.10.
String emulatorHost() {
  const override = String.fromEnvironment('EMULATOR_HOST');
  if (override.isNotEmpty) return override;
  if (kIsWeb && Uri.base.host.isNotEmpty) return Uri.base.host;
  return '127.0.0.1';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'demo-api-key',
      appId: '1:1:web:1',
      messagingSenderId: '1',
      projectId: kProjectId,
      authDomain: 'localhost',
      storageBucket: 'demo-rak.appspot.com',
    ),
  );
  FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: false);
  final host = emulatorHost();
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  runApp(const RakApp());
}

class RakApp extends StatelessWidget {
  const RakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rak.',
      debugShowCheckedModeBanner: false,
      theme: rakTheme(),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat sesi.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          final user = snapshot.data;
          return user == null ? const LoginPage() : HomePage(user: user);
        },
      ),
    );
  }
}
