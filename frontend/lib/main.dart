import 'package:flutter/material.dart';

import 'screens/auth_page.dart';
import 'screens/home_page.dart';
import 'services/api_service.dart';

void main() {
  const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:18083/api',
  );
  runApp(ItemsManageApp(api: ApiService(apiBaseUrl)));
}

class ItemsManageApp extends StatelessWidget {
  const ItemsManageApp({super.key, required this.api});

  final ApiService api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '物品库存管理',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff1769aa)),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: AuthGate(api: api),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.api});

  final ApiService api;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _loading = true;
  bool _authenticated = false;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final authenticated = await widget.api.restoreSession();
    if (mounted)
      setState(() {
        _authenticated = authenticated;
        _loading = false;
      });
  }

  void _onAuthenticated() => setState(() => _authenticated = true);

  Future<void> _logout() async {
    await widget.api.logout();
    if (mounted) setState(() => _authenticated = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return _authenticated
        ? HomePage(api: widget.api, onLogout: _logout)
        : AuthPage(api: widget.api, onAuthenticated: _onAuthenticated);
  }
}
