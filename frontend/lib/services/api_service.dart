import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/item.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ApiService {
  ApiService(String baseUrl)
    : baseUrl = baseUrl.replaceFirst(RegExp(r'/$'), '');
  final String baseUrl;
  static const _tokenKey = 'auth_token';
  String? _token;

  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  Future<bool> restoreSession() async {
    final preferences = await SharedPreferences.getInstance();
    _token = preferences.getString(_tokenKey);
    if (!isAuthenticated) return false;
    try {
      await _request('GET', '/auth/me');
      return true;
    } on ApiException {
      await clearToken();
      return false;
    }
  }

  Future<void> register({
    required String email,
    required String password,
  }) async {
    await _request(
      'POST',
      '/auth/register',
      body: {'email': email, 'password': password},
      authenticated: false,
    );
  }

  Future<void> login({required String email, required String password}) async {
    final response = await _request(
      'POST',
      '/auth/login',
      body: {'email': email, 'password': password},
      authenticated: false,
    );
    _token = response['token'] as String?;
    if (!isAuthenticated) throw const ApiException('登录响应无效，请稍后重试。');
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_tokenKey, _token!);
  }

  Future<void> logout() async {
    try {
      if (isAuthenticated) await _request('POST', '/auth/logout');
    } finally {
      await clearToken();
    }
  }

  Future<void> clearToken() async {
    _token = null;
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_tokenKey);
  }

  Future<List<Item>> fetchItems({
    String? category,
    bool lowStock = false,
  }) async {
    final query = <String, String>{'pageSize': '100'};
    if (category != null && category.isNotEmpty) query['category'] = category;
    if (lowStock) query['lowStock'] = 'true';
    final response = await _request('GET', '/items', query: query);
    return (response['data'] as List)
        .map((e) => Item.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<String>> fetchCategories() async {
    final response = await _request('GET', '/categories');
    return (response['data'] as List).map((value) => value.toString()).toList();
  }

  Future<Item> createItem({
    required String name,
    required String category,
    required String unit,
    required String threshold,
  }) async {
    final response = await _request(
      'POST',
      '/items',
      body: {
        'name': name,
        'category': category,
        'unit': unit,
        'lowStockThreshold': threshold,
      },
    );
    return Item.fromJson(response);
  }

  Future<Item> updateItem(
    Item item, {
    required String name,
    required String category,
    required String unit,
    required String threshold,
  }) async {
    final response = await _request(
      'PUT',
      '/items/${item.id}',
      body: {
        'name': name,
        'category': category,
        'unit': unit,
        'lowStockThreshold': threshold,
      },
    );
    return Item.fromJson(response);
  }

  Future<Item> changeStock(
    Item item, {
    required bool inbound,
    required String quantity,
    String? remark,
  }) async {
    final response = await _request(
      'POST',
      '/items/${item.id}/${inbound ? 'stock-in' : 'stock-out'}',
      body: {'quantity': quantity, 'remark': remark ?? ''},
    );
    return Item.fromJson(response['item'] as Map<String, dynamic>);
  }

  Future<List<StockRecord>> fetchRecords(Item item) async {
    final response = await _request('GET', '/items/${item.id}/records');
    return (response['data'] as List)
        .map((e) => StockRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final headers = {'Content-Type': 'application/json'};
    if (authenticated && isAuthenticated)
      headers['Authorization'] = 'Bearer $_token';
    late http.Response response;
    try {
      switch (method) {
        case 'POST':
          response = await http.post(
            uri,
            headers: headers,
            body: jsonEncode(body),
          );
          break;
        case 'PUT':
          response = await http.put(
            uri,
            headers: headers,
            body: jsonEncode(body),
          );
          break;
        default:
          response = await http.get(uri, headers: headers);
      }
    } catch (_) {
      throw const ApiException('无法连接后端，请检查服务器地址和网络。');
    }
    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errors = decoded['errors'] is Map
          ? (decoded['errors'] as Map).values.join('\n')
          : '';
      throw ApiException(
        '${decoded['message'] ?? '请求失败'}${errors.isEmpty ? '' : '\n$errors'}',
      );
    }
    return decoded;
  }
}
