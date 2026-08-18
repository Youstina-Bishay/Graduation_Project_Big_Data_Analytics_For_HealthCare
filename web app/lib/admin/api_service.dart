import 'dart:convert';
import 'package:http/http.dart' as http;

/// Central place for every call to the backend.
/// Base URL + auth token live here so screens never hardcode either.
class ApiServiceAdmin {
  ApiServiceAdmin._();
  static final ApiServiceAdmin instance = ApiServiceAdmin._();

  static const String baseUrl = 'https://islam20-stroke-backend.hf.space/api';

  /// Token returned by /auth/login/, kept in memory for the session.
  String? _token;

  bool get isLoggedIn => _token != null;

  void setToken(String token) => _token = token;

  void clearToken() => _token = null;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Token $_token',
      };

  // ── Auth ────────────────────────────────────────────────
  /// POST /auth/login/  { username, password }
  /// Returns the raw decoded JSON so the caller can inspect `user.is_staff`.
  Future<Map<String, dynamic>> login(String username, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/login/'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    final body = _decode(res.body);

    if (res.statusCode != 200) {
      throw ApiException(_extractError(body) ?? 'Login failed', res.statusCode);
    }

    final token = body['token'] as String?;
    if (token == null || token.isEmpty) {
      throw ApiException('No token returned by server', res.statusCode);
    }
    _token = token;
    return body;
  }

  // ── Doctors ─────────────────────────────────────────────
  /// GET /admin/doctors/pending/
  Future<List<dynamic>> fetchPendingDoctors() async {
    final res = await http.get(
      Uri.parse('$baseUrl/admin/doctors/pending/'),
      headers: _headers,
    );
    return _extractList(res, 'Failed to load pending doctors');
  }

  /// GET /admin/doctors/  (approved doctors)
  Future<List<dynamic>> fetchAllDoctors() async {
    final res = await http.get(
      Uri.parse('$baseUrl/admin/doctors/'),
      headers: _headers,
    );
    return _extractList(res, 'Failed to load doctors');
  }

  /// POST /admin/doctors/{id}/approve/
  Future<void> approveDoctor(String id) async {
    final res = await http.post(
      Uri.parse('$baseUrl/admin/doctors/$id/approve/'),
      headers: _headers,
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final body = _decode(res.body);
      throw ApiException(_extractError(body) ?? 'Failed to approve doctor', res.statusCode);
    }
  }

  /// POST /admin/doctors/{id}/reject/
  Future<void> rejectDoctor(String id) async {
    final res = await http.post(
      Uri.parse('$baseUrl/admin/doctors/$id/reject/'),
      headers: _headers,
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final body = _decode(res.body);
      throw ApiException(_extractError(body) ?? 'Failed to reject doctor', res.statusCode);
    }
  }

  // ── Dashboard ───────────────────────────────────────────
  /// GET /dashboard/overview/
  Future<Map<String, dynamic>> fetchDashboardOverview() async {
    final res = await http.get(
      Uri.parse('$baseUrl/dashboard/overview/'),
      headers: _headers,
    );
    final body = _decode(res.body);
    if (res.statusCode != 200) {
      throw ApiException(_extractError(body) ?? 'Failed to load dashboard', res.statusCode);
    }
    return body;
  }

  // ── helpers ─────────────────────────────────────────────
  Map<String, dynamic> _decode(String raw) {
    if (raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      return {};
    } catch (_) {
      return {};
    }
  }

  Future<List<dynamic>> _extractList(http.Response res, String fallbackError) async {
    final decoded = res.body.isEmpty ? null : jsonDecode(res.body);

    if (res.statusCode != 200) {
      final body = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
      throw ApiException(_extractError(body) ?? fallbackError, res.statusCode);
    }

    if (decoded is Map<String, dynamic> && decoded['data'] is List) {
      return decoded['data'] as List<dynamic>;
    }
    if (decoded is List) return decoded;
    return [];
  }

  String? _extractError(Map<String, dynamic> body) {
    return body['message']?.toString() ??
        body['detail']?.toString() ??
        body['error']?.toString();
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}
