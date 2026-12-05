import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'config/supabase_config.dart';
import 'models/user_model.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/supabase_auth_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR', null);
  Intl.defaultLocale = 'tr_TR';

  // Supabase Bulut Altyapısı Başlatma
  await SupabaseConfig.initialize();

  runApp(const FisApp());
}

class FisApp extends StatefulWidget {
  const FisApp({super.key});

  @override
  State<FisApp> createState() => _FisAppState();
}

class _FisAppState extends State<FisApp> {
  UserModel? _currentUser;
  bool _isCheckingAuth = true;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final user = await SupabaseAuthService.getCurrentUser();
    setState(() {
      _currentUser = user;
      _isCheckingAuth = false;
    });
  }

  void _onAuthenticated(UserModel user) {
    setState(() {
      _currentUser = user;
    });
  }

  void _onLogout() {
    setState(() {
      _currentUser = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FişApp',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: _isCheckingAuth
          ? const Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppTheme.financeBlue),
                    SizedBox(height: 16),
                    Text(
                      'FişApp Bulut Altyapısına Bağlanıyor...',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          : (_currentUser != null
              ? HomeScreen(
                  user: _currentUser!,
                  onLogout: _onLogout,
                )
              : AuthScreen(
                  onAuthenticated: _onAuthenticated,
                )),
    );
  }
}
