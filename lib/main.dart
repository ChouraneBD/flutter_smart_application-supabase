import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_smart_application/screens/home.page.dart';
import 'package:flutter_smart_application/screens/login.page.dart';
import 'package:flutter_smart_application/screens/register.page.dart';
import 'package:flutter_smart_application/screens/ai_chat.page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://hzhfcizsxiyhdyowfszn.supabase.co',
    publishableKey: 'sb_publishable_3iJSC7I8Mi3fJs04J8fS6g_ULTJVP_8',
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final StreamSubscription<AuthState> _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((
      authState,
    ) {
      if (authState.event == AuthChangeEvent.signedOut) {
        _navigatorKey.currentState?.pushNamedAndRemoveUntil<void>(
          '/login',
          (route) => false,
        );
      }
    });
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      initialRoute: '/login',
      onGenerateRoute: (settings) {
        final routeName = settings.name;
        final requiresAuthentication =
            routeName == '/home' || routeName == '/ai/chat';

        if (requiresAuthentication &&
            Supabase.instance.client.auth.currentSession == null) {
          return MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/login'),
            builder: (_) => LoginPage(),
          );
        }

        switch (routeName) {
          case '/login':
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => LoginPage(),
            );
          case '/register':
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => RegisterPage(),
            );
          case '/home':
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const HomePage(),
            );
          case '/ai/chat':
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const AIChatPage(),
            );
        }

        return null;
      },
    );
  }
}
