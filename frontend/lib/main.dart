import 'package:flutter/material.dart';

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
      home: HomePage(api: api),
    );
  }
}
