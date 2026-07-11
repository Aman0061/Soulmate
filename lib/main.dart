import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/design_system.dart';
import 'core/providers/theme_provider.dart';
import 'core/services/env.dart';
import 'features/auth/screens/splash_screen.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await Env.load();
  
  // Initialize Supabase
  await Supabase.initialize(
    url: Env.get('SUPABASE_URL'),
    // ignore: deprecated_member_use
    anonKey: Env.get('SUPABASE_ANON_KEY'),
  );

  // Initialize Russian date formatting for day counter and moments feed
  await initializeDateFormatting('ru', null);
  
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final accentColor = ref.watch(accentColorProvider);



    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Soulmate',
      debugShowCheckedModeBanner: false,
      theme: AppThemes.lightTheme(accentColor),
      darkTheme: AppThemes.darkTheme(accentColor),
      themeMode: themeMode,
      home: const SplashScreen(),
    );
  }
}
