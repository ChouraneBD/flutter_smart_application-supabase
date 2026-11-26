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

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      initialRoute: '/login',
      routes: {
        '/login': (context) => LoginPage(),
        '/register': (context) => RegisterPage(),
        '/home': (context) => HomePage(),
        '/ai/chat': (context) => AIChatPage(),
      },
    );
  }
}
