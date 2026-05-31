import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/home_screen.dart';  

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://imshsgusmhdhbkwkmqwc.supabase.co',
    anonKey: 'sb_publishable_Kw-3PhXMDDi-ESrUpo1xyg_5htZLsK8',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

   @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Room Finder',
      theme: ThemeData(
        primarySwatch: Colors.green,
      ),
      // ALWAYS start with Home Screen first
      home: const HomeScreen(),  // Changed from initialRoute
      routes: {
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignUpScreen(),
        '/home': (context) => const HomeScreen(),
      },
    );
  }
}

class AuthCheck extends StatelessWidget {
  const AuthCheck({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;
    
    // If logged in, go to Home Screen
    if (session != null) {
      return const HomeScreen();
    }
    // If not logged in, still show Home Screen (e-commerce style)
    return const HomeScreen();
  }
}