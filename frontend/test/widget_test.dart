import 'package:flutter_test/flutter_test.dart';

import 'package:items_manage_app/services/api_service.dart';

void main() {
  test('ApiService removes a trailing slash from the base URL', () {
    final api = ApiService('http://10.0.2.2:18083/api/');
    expect(api.baseUrl, 'http://10.0.2.2:18083/api');
  });
}
