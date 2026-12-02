import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// آدرس پیش‌فرض سرور؛ هنگام ساخت اپ با --dart-define=SERVER_URL=... تعیین می‌شود.
const String kDefaultServerUrl = String.fromEnvironment('SERVER_URL');

class ApiException implements Exception {
  ApiException(this.message, [this.status]);
  final String message;
  final int? status;

  @override
  String toString() => message;
}

class NetworkException extends ApiException {
  NetworkException()
      : super('اتصال به سرور برقرار نشد. اینترنت خود را بررسی کنید.');
}

class CachedResult {
  CachedResult(this.data, this.offline);
  final dynamic data;
  final bool offline;
}

class Api {
  Api._();
  static final Api instance = Api._();

  static const Duration _timeout = Duration(seconds: 20);

  late SharedPreferences _prefs;
  final ValueNotifier<bool> loggedIn = ValueNotifier<bool>(false);

  String baseUrl = '';
  String? token;
  String username = '';
  String fullName = '';
  String role = '';

  bool get isFamily => role == 'parent' || role == 'student';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    baseUrl = _prefs.getString('base_url') ?? kDefaultServerUrl;
    token = _prefs.getString('token');
    username = _prefs.getString('username') ?? '';
    fullName = _prefs.getString('full_name') ?? '';
    role = _prefs.getString('role') ?? '';
    loggedIn.value = token != null && token!.isNotEmpty;
  }

  // ---------- آدرس سرور ----------

  static bool _isPrivateHost(String host) {
    if (host == 'localhost') return true;
    final parts = host.split('.');
    if (parts.length != 4) return false;
    final nums = parts.map((p) => int.tryParse(p)).toList();
    if (nums.any((n) => n == null)) return false;
    final a = nums[0]!;
    final b = nums[1]!;
    return a == 10 ||
        a == 127 ||
        (a == 192 && b == 168) ||
        (a == 172 && b >= 16 && b <= 31);
  }

  static String normalizeServerUrl(String raw) {
    var text = raw.trim();
    while (text.endsWith('/')) {
      text = text.substring(0, text.length - 1);
    }
    if (!text.contains('://')) {
      final host = Uri.tryParse('http://$text')?.host ?? '';
      text = (_isPrivateHost(host) ? 'http://' : 'https://') + text;
    }
    return text;
  }

  /// پیام خطا را برمی‌گرداند؛ اگر آدرس درست باشد null.
  /// آدرس http فقط برای شبکه‌ی داخلی (مثل 192.168.x.x) پذیرفته می‌شود.
  static String? checkServerUrl(String raw) {
    if (raw.trim().isEmpty) return 'آدرس سرور را وارد کنید';
    final uri = Uri.tryParse(normalizeServerUrl(raw));
    if (uri == null || uri.host.isEmpty) return 'آدرس سرور نامعتبر است';
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      return 'آدرس باید با http یا https شروع شود';
    }
    if (uri.scheme == 'http' && !_isPrivateHost(uri.host)) {
      return 'برای آدرس اینترنتی باید از https استفاده کنید';
    }
    return null;
  }

  Future<void> setServerUrl(String raw) async {
    baseUrl = normalizeServerUrl(raw);
    await _prefs.setString('base_url', baseUrl);
  }

  // ---------- درخواست‌ها ----------

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    if (baseUrl.isEmpty) throw ApiException('آدرس سرور تنظیم نشده است');
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
    };
    final t = token;
    if (auth && t != null) headers['Authorization'] = 'Bearer $t';
    final encoded = body == null ? null : jsonEncode(body);

    http.Response res;
    try {
      if (method == 'POST') {
        res = await http
            .post(uri, headers: headers, body: encoded)
            .timeout(_timeout);
      } else {
        res = await http.get(uri, headers: headers).timeout(_timeout);
      }
    } catch (_) {
      throw NetworkException();
    }

    dynamic data;
    if (res.bodyBytes.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(res.bodyBytes));
      } catch (_) {
        data = null;
      }
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    if (res.statusCode == 401 && auth && token != null) {
      await _clearSession();
    }
    throw ApiException(_errorText(data, res.statusCode), res.statusCode);
  }

  static String _errorText(dynamic data, int status) {
    if (data is Map) {
      final detail = data['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
      if (detail is List) return 'اطلاعات واردشده معتبر نیست';
    }
    if (status == 429) return 'تلاش‌های زیاد؛ کمی بعد دوباره امتحان کنید';
    return 'خطای سرور ($status)';
  }

  Future<dynamic> get(String path) => _request('GET', path);

  Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _request('POST', path, body: body);

  /// خواندن با ذخیره‌ی محلی: بدون اتصال، آخرین پاسخ ذخیره‌شده برمی‌گردد.
  Future<CachedResult> getCached(String path) async {
    final key = 'cache:$username:$path';
    try {
      final data = await _request('GET', path);
      await _prefs.setString(key, jsonEncode(data));
      return CachedResult(data, false);
    } on NetworkException {
      final raw = _prefs.getString(key);
      if (raw != null) return CachedResult(jsonDecode(raw), true);
      rethrow;
    }
  }

  // ---------- ورود و خروج ----------

  Future<void> login(String user, String password) async {
    final data = await _request(
      'POST',
      '/auth/login',
      body: {'username': user.trim(), 'password': password},
      auth: false,
    );
    if (data is! Map || data['token'] == null) {
      throw ApiException('پاسخ نامعتبر از سرور');
    }
    token = '${data['token']}';
    username = '${data['username'] ?? user.trim()}';
    fullName = '${data['full_name'] ?? username}';
    role = '${data['role'] ?? ''}';
    await _prefs.setString('token', token!);
    await _prefs.setString('username', username);
    await _prefs.setString('full_name', fullName);
    await _prefs.setString('role', role);
    loggedIn.value = true;
  }

  Future<void> logout() async {
    try {
      await _request('POST', '/auth/logout', body: {});
    } catch (_) {
      // حتی اگر اتصال نباشد، از روی گوشی خارج می‌شویم
    }
    await _clearSession();
  }

  Future<void> _clearSession() async {
    token = null;
    username = '';
    fullName = '';
    role = '';
    for (final key in _prefs.getKeys().toList()) {
      if (key == 'token' ||
          key == 'username' ||
          key == 'full_name' ||
          key == 'role' ||
          key.startsWith('cache:')) {
        await _prefs.remove(key);
      }
    }
    loggedIn.value = false;
  }
}
