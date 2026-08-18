import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

// ─── Custom Exception ─────────────────────────────────────────
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

// ─── Debug Logger ─────────────────────────────────────────────
void _log(String section, String msg) {
  if (kDebugMode) debugPrint('🔷 [$section] $msg');
}

void _logReq(String method, String url, {Map? body}) {
  if (!kDebugMode) return;
  debugPrint('');
  debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  debugPrint('📤 $method → $url');
  if (body != null) debugPrint('   Body: $body');
}

void _logRes(http.Response res) {
  if (!kDebugMode) return;
  final ok = res.statusCode >= 200 && res.statusCode < 300;
  debugPrint('${ok ? "✅" : "❌"} Response: ${res.statusCode}');
  final preview = res.body.length > 500 ? '${res.body.substring(0, 500)}...' : res.body;
  debugPrint('   Body: $preview');
  debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  debugPrint('');
}

void _logErr(String section, dynamic e) {
  if (!kDebugMode) return;
  debugPrint('🔴 [$section] ERROR: $e');
  debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  debugPrint('');
}

const _kTimeout = Duration(seconds: 30);
const _kShortTimeout = Duration(seconds: 10);

class ApiService {
  // ✅ Base URL — Django backend on HuggingFace Spaces
  static const String baseUrl = 'https://islam20-stroke-backend.hf.space/api';

  // ─── Token persistence keys ───────────────────────────────
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'auth_user';

  // ─── Headers ──────────────────────────────────────────────
  static Map<String, String> _headers(String token) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (token.isNotEmpty) 'Authorization': 'Token $token',
  };

  static Map<String, String> _multipartHeaders(String token) => {
    'Accept': 'application/json',
    if (token.isNotEmpty) 'Authorization': 'Token $token',
  };

  // ─── Helper: parse response ───────────────────────────────
  static Map<String, dynamic> _parseJson(http.Response res, String section) {
    final body = res.body.trimLeft();
    if (!body.startsWith('{') && !body.startsWith('[')) {
      throw ApiException(
        'استجابة غير متوقعة من الخادم (${res.statusCode})',
        statusCode: res.statusCode,
      );
    }
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is List) return {'success': true, 'data': decoded};
      throw ApiException('صيغة غير معروفة من الخادم', statusCode: res.statusCode);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('خطأ في تحليل البيانات: $e', statusCode: res.statusCode);
    }
  }

  // ══════════════════════════════════════════
  // Token persistence (SharedPreferences)
  // ══════════════════════════════════════════

  static Future<void> saveSession({
    required String token,
    Map<String, dynamic>? user,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    if (user != null) {
      await prefs.setString(_userKey, jsonEncode(user));
    }
  }

  static Future<String?> getSavedToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<Map<String, dynamic>?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  // ══════════════════════════════════════════
  // Auth APIs
  // ══════════════════════════════════════════

  /// POST /api/auth/login/
  static Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    final url = '$baseUrl/auth/login/';
    _logReq('POST', url, body: {'username': username, 'password': '***'});
    try {
      final res = await http
          .post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      )
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'login');
      if (res.statusCode == 200 && data['success'] == true) {
        final token = (data['token'] ?? '').toString();
        if (token.isNotEmpty) {
          await saveSession(
            token: token,
            user: data['user'] as Map<String, dynamic>?,
          );
        }
        _log('login', 'token=${token.isNotEmpty ? "saved" : "MISSING"}');
        return data;
      }
      final msg = data['message'] ?? data['detail'] ?? data['error'] ?? 'فشل تسجيل الدخول';
      throw ApiException(msg.toString(), statusCode: res.statusCode);
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('login', e);
      throw ApiException('تعذّر الاتصال بالخادم: $e');
    }
  }

  /// POST /api/auth/register/
  static Future<Map<String, dynamic>> register({
    required String username,
    required String password,
    String email = '',
    String medicalLicense = '',
  }) async {
    final url = '$baseUrl/auth/register/';
    _logReq('POST', url, body: {'username': username, 'email': email});
    try {
      final res = await http
          .post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password': password,
          if (email.isNotEmpty) 'email': email,
          if (medicalLicense.isNotEmpty) 'medical_license': medicalLicense,
        }),
      )
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'register');
      final ok = (res.statusCode == 200 || res.statusCode == 201) &&
          (data['success'] == true || data['token'] != null);
      if (ok) {
        final token = (data['token'] ?? '').toString();
        if (token.isNotEmpty) {
          await saveSession(
            token: token,
            user: data['user'] as Map<String, dynamic>?,
          );
        }
        return data;
      }
      String msg = 'فشل إنشاء الحساب';
      if (data['errors'] is Map) {
        final errs = data['errors'] as Map;
        msg = errs.entries.map((e) => '${e.key}: ${e.value}').join('\n');
      } else if (data['message'] != null) {
        msg = data['message'].toString();
      } else if (data['detail'] != null) {
        msg = data['detail'].toString();
      }
      throw ApiException(msg, statusCode: res.statusCode);
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('register', e);
      throw ApiException('تعذّر الاتصال بالخادم: $e');
    }
  }

  /// POST /api/auth/logout/
  static Future<void> logout(String token) async {
    final url = '$baseUrl/auth/logout/';
    _logReq('POST', url);
    try {
      await http
          .post(Uri.parse(url), headers: _headers(token))
          .timeout(_kShortTimeout);
    } catch (_) {
    } finally {
      await clearSession();
    }
  }

  // ══════════════════════════════════════════
  // Patient Management APIs
  // ══════════════════════════════════════════

  /// GET /api/patients/
  static Future<List<Patient>> getPatients(String token) async {
    final url = '$baseUrl/patients/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getPatients');
      if (data['success'] == true) {
        final list = (data['data'] as List)
            .map((e) => Patient.fromJson(e as Map<String, dynamic>))
            .toList();
        _log('getPatients', 'count=${list.length}');
        return list;
      }
      throw ApiException(data['message']?.toString() ?? 'فشل تحميل المرضى');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('getPatients', e);
      throw ApiException('تعذّر تحميل المرضى: $e');
    }
  }

  /// GET /api/patients/{id}/
  static Future<Map<String, dynamic>> getPatientDetail(int id, String token) async {
    final url = '$baseUrl/patients/$id/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getPatientDetail');
      if (data['success'] == true) return data;
      throw ApiException(data['message']?.toString() ?? 'لم يُعثر على المريض');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('getPatientDetail', e);
      throw ApiException('تعذّر تحميل بيانات المريض: $e');
    }
  }

  /// GET /api/patients/{id}/ — يرجع Patient فقط
  static Future<Patient> getPatient(int id, String token) async {
    final detail = await getPatientDetail(id, token);
    return Patient.fromJson(detail['patient'] as Map<String, dynamic>);
  }

  /// POST /api/patients/
  static Future<Patient> createPatient({
    required String fullName,
    required int age,
    required String sex,
    required String token,
  }) async {
    final url = '$baseUrl/patients/';
    final body = {'full_name': fullName, 'age': age, 'sex': sex};
    _logReq('POST', url, body: body);
    try {
      final res = await http
          .post(Uri.parse(url), headers: _headers(token), body: jsonEncode(body))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'createPatient');
      if (data['success'] == true) return Patient.fromJson(data['data'] as Map<String, dynamic>);
      throw ApiException(
        data['errors']?.toString() ?? data['message']?.toString() ?? 'فشل إنشاء المريض',
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('createPatient', e);
      throw ApiException('تعذّر إنشاء المريض: $e');
    }
  }

  /// PUT /api/patients/{id}/
  static Future<Patient> updatePatient({
    required int id,
    required Map<String, dynamic> updates,
    required String token,
  }) async {
    final url = '$baseUrl/patients/$id/';
    _logReq('PUT', url, body: updates);
    try {
      final res = await http
          .put(Uri.parse(url), headers: _headers(token), body: jsonEncode(updates))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'updatePatient');
      if (data['success'] == true) return Patient.fromJson(data['data'] as Map<String, dynamic>);
      throw ApiException(data['message']?.toString() ?? 'فشل تحديث المريض');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('updatePatient', e);
      throw ApiException('تعذّر تحديث المريض: $e');
    }
  }

  /// DELETE /api/patients/{id}/
  static Future<void> deletePatient(int id, String token) async {
    final url = '$baseUrl/patients/$id/';
    _logReq('DELETE', url);
    try {
      final res = await http
          .delete(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      if (res.statusCode == 204 || res.statusCode == 200) return;
      final data = _parseJson(res, 'deletePatient');
      throw ApiException(data['message']?.toString() ?? 'فشل حذف المريض');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('deletePatient', e);
      throw ApiException('تعذّر حذف المريض: $e');
    }
  }

  /// GET /api/patients/search/?q=...
  static Future<List<Patient>> searchPatients(String query, String token) async {
    final url = '$baseUrl/patients/search/?q=${Uri.encodeQueryComponent(query)}';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'searchPatients');
      if (data['success'] == true) {
        return (data['data'] as List)
            .map((e) => Patient.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw ApiException(data['message']?.toString() ?? 'فشل البحث');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('searchPatients', e);
      throw ApiException('تعذّر البحث: $e');
    }
  }

  // ══════════════════════════════════════════
  // Predictions APIs
  // ══════════════════════════════════════════

  /// GET /api/predictions/?risk=High|Medium|Low
  static Future<List<Prediction>> getPredictions(String token, [String? riskFilter]) async {
    String url = '$baseUrl/predictions/';
    if (riskFilter != null && riskFilter.isNotEmpty && riskFilter != 'All') {
      url += '?risk=${Uri.encodeQueryComponent(riskFilter)}';
    }
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getPredictions');
      if (data['success'] == true) {
        final list = (data['data'] as List)
            .map((e) => Prediction.fromJson(e as Map<String, dynamic>))
            .toList();
        _log('getPredictions', 'count=${list.length}');
        return list;
      }
      throw ApiException(data['message']?.toString() ?? 'فشل تحميل التوقعات');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('getPredictions', e);
      throw ApiException('تعذّر تحميل التوقعات: $e');
    }
  }

  /// GET /api/predictions/{id}/
  static Future<Prediction> getPrediction(int id, String token) async {
    final url = '$baseUrl/predictions/$id/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getPrediction');
      if (data['success'] == true) return Prediction.fromJson(data['data'] as Map<String, dynamic>);
      throw ApiException(data['message']?.toString() ?? 'لم يُعثر على التوقع');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('getPrediction', e);
      throw ApiException('تعذّر تحميل التوقع: $e');
    }
  }

  /// GET /api/predictions/patient/{patient_id}/
  static Future<List<Prediction>> getPatientPredictions(int patientId, String token) async {
    final url = '$baseUrl/predictions/patient/$patientId/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getPatientPredictions');
      if (data['success'] == true) {
        final raw = (data['predictions'] ?? data['data']) as List? ?? [];
        return raw
            .map((e) => Prediction.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      _logErr('getPatientPredictions', e);
      return [];
    }
  }

  /// GET /api/predictions/high-risk/
  static Future<List<Prediction>> getHighRiskPredictions(String token) async {
    final url = '$baseUrl/predictions/high-risk/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getHighRiskPredictions');
      if (data['success'] == true) {
        return (data['data'] as List)
            .map((e) => Prediction.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw ApiException(data['message']?.toString() ?? 'فشل تحميل المرضى عاليين الخطر');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('getHighRiskPredictions', e);
      throw ApiException('تعذّر تحميل المرضى عاليين الخطر: $e');
    }
  }

  /// POST /api/predict/  (Clinical only — JSON body)
  static Future<PredictionResult> makePrediction(PredictionInput input, String token) async {
    final url = '$baseUrl/predict/';
    final body = input.toJson();
    _logReq('POST', url, body: body);
    try {
      final res = await http
          .post(Uri.parse(url), headers: _headers(token), body: jsonEncode(body))
          .timeout(const Duration(seconds: 45));
      _logRes(res);
      final data = _parseJson(res, 'makePrediction');
      if (data['success'] == true) return PredictionResult.fromJson(data);
      throw ApiException(data['message']?.toString() ?? 'فشل التوقع');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('makePrediction', e);
      throw ApiException('تعذّر الاتصال بالخادم: $e');
    }
  }

  /// POST /api/predict/  (مع CT Scan — multipart/form-data)
  static Future<PredictionResult> makePredictionWithImage({
    required PredictionInput input,
    required Uint8List ctScanBytes,
    required String ctScanName,
    required String token,
  }) async {
    final url = '$baseUrl/predict/';
    _logReq('POST (multipart)', url);
    try {
      final req = http.MultipartRequest('POST', Uri.parse(url));
      req.headers.addAll(_multipartHeaders(token));

      // ✅ استخدام toFormFields() — كل القيم String صريحة وآمنة
      // بدل body.forEach((k, v) => req.fields[k] = v.toString()) القديمة
      req.fields.addAll(input.toFormFields());

      // ✅ log للـ fields عشان نتأكد من القيم
      _log('makePredictionWithImage', 'fields=${req.fields}');

      // CT scan file
      req.files.add(
        http.MultipartFile.fromBytes(
          'ct_scan',
          ctScanBytes,
          filename: ctScanName,
        ),
      );

      final streamed = await req.send().timeout(const Duration(seconds: 90));
      final res = await http.Response.fromStream(streamed);
      _logRes(res);

      final data = _parseJson(res, 'makePredictionWithImage');
      if (data['success'] == true) return PredictionResult.fromJson(data);
      throw ApiException(data['message']?.toString() ?? 'فشل التوقع مع الصورة');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('makePredictionWithImage', e);
      throw ApiException('تعذّر الاتصال بالخادم: $e');
    }
  }

  // ══════════════════════════════════════════
  // Dashboard API
  // ══════════════════════════════════════════

  /// GET /api/dashboard/overview/
  static Future<DashboardStats> getDashboard(String token) async {
    final url = '$baseUrl/dashboard/overview/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getDashboard');
      if (data['success'] == true) return DashboardStats.fromJson(data);
      throw ApiException(data['message']?.toString() ?? 'فشل تحميل الإحصائيات');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('getDashboard', e);
      throw ApiException('تعذّر تحميل الإحصائيات: $e');
    }
  }

  // ══════════════════════════════════════════
  // Prescriptions APIs
  // ══════════════════════════════════════════

  /// POST /api/prescriptions/create/
  static Future<Prescription> createPrescription({
    required int patientId,
    required String prescriptionText,
    required String token,
  }) async {
    final url = '$baseUrl/prescriptions/create/';
    final body = {'patient_id': patientId, 'prescription': prescriptionText};
    _logReq('POST', url, body: body);
    try {
      final res = await http
          .post(Uri.parse(url), headers: _headers(token), body: jsonEncode(body))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'createPrescription');
      if (data['success'] == true) return Prescription.fromJson(data['data'] as Map<String, dynamic>);
      throw ApiException(data['message']?.toString() ?? 'فشل حفظ الروشتة');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('createPrescription', e);
      throw ApiException('تعذّر حفظ الروشتة: $e');
    }
  }

  /// GET /api/prescriptions/my/
  static Future<List<Prescription>> getMyPrescriptions(String token) async {
    final url = '$baseUrl/prescriptions/my/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getMyPrescriptions');
      if (data['success'] == true) {
        return (data['data'] as List)
            .map((e) => Prescription.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      _logErr('getMyPrescriptions', e);
      return [];
    }
  }

  /// GET /api/prescriptions/patient/{patient_id}/
  static Future<List<Prescription>> getPatientPrescriptions(int patientId, String token) async {
    final url = '$baseUrl/prescriptions/patient/$patientId/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getPatientPrescriptions');
      if (data['success'] == true) {
        return (data['data'] as List)
            .map((e) => Prescription.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      _logErr('getPatientPrescriptions', e);
      return [];
    }
  }

  /// GET /api/prescriptions/{id}/
  static Future<Prescription> getPrescription(int id, String token) async {
    final url = '$baseUrl/prescriptions/$id/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getPrescription');
      if (data['success'] == true) return Prescription.fromJson(data['data'] as Map<String, dynamic>);
      throw ApiException(data['message']?.toString() ?? 'لم يُعثر على الروشتة');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('getPrescription', e);
      throw ApiException('تعذّر تحميل الروشتة: $e');
    }
  }

  /// PUT /api/prescriptions/{id}/update/
  static Future<Prescription> updatePrescription({
    required int id,
    required String prescriptionText,
    required String token,
  }) async {
    final url = '$baseUrl/prescriptions/$id/update/';
    final body = {'prescription': prescriptionText};
    _logReq('PUT', url, body: body);
    try {
      final res = await http
          .put(Uri.parse(url), headers: _headers(token), body: jsonEncode(body))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'updatePrescription');
      if (data['success'] == true) return Prescription.fromJson(data['data'] as Map<String, dynamic>);
      throw ApiException(data['message']?.toString() ?? 'فشل تعديل الروشتة');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('updatePrescription', e);
      throw ApiException('تعذّر تعديل الروشتة: $e');
    }
  }

  /// DELETE /api/prescriptions/{id}/delete/
  static Future<void> deletePrescription(int id, String token) async {
    final url = '$baseUrl/prescriptions/$id/delete/';
    _logReq('DELETE', url);
    try {
      final res = await http
          .delete(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      if (res.statusCode == 204 || res.statusCode == 200) return;
      final data = _parseJson(res, 'deletePrescription');
      throw ApiException(data['message']?.toString() ?? 'فشل حذف الروشتة');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('deletePrescription', e);
      throw ApiException('تعذّر حذف الروشتة: $e');
    }
  }

  // ══════════════════════════════════════════
  // Self-Evolving System APIs
  // ══════════════════════════════════════════

  /// POST /api/self-evolving/confirm/{prediction_id}/
  static Future<Map<String, dynamic>> confirmDiagnosis({
    required int predictionId,
    required String confirmedLabel,
    required String token,
  }) async {
    final url = '$baseUrl/self-evolving/confirm/$predictionId/';
    final body = {'confirmed_label': confirmedLabel};
    _logReq('POST', url, body: body);
    try {
      final res = await http
          .post(Uri.parse(url), headers: _headers(token), body: jsonEncode(body))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'confirmDiagnosis');
      if (data['success'] == true) return data;
      throw ApiException(data['message']?.toString() ?? 'فشل تأكيد التشخيص');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('confirmDiagnosis', e);
      throw ApiException('تعذّر تأكيد التشخيص: $e');
    }
  }

  /// GET /api/self-evolving/registry/
  static Future<Map<String, dynamic>> getModelRegistry(String token) async {
    final url = '$baseUrl/self-evolving/registry/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getModelRegistry');
      if (data['success'] == true) return data;
      throw ApiException(data['message']?.toString() ?? 'فشل تحميل السجل');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('getModelRegistry', e);
      throw ApiException('تعذّر تحميل سجل النماذج: $e');
    }
  }

  /// POST /api/self-evolving/rollback/
  static Future<Map<String, dynamic>> rollbackModel({
    required String versionName,
    required String token,
  }) async {
    final url = '$baseUrl/self-evolving/rollback/';
    final body = {'version_name': versionName};
    _logReq('POST', url, body: body);
    try {
      final res = await http
          .post(Uri.parse(url), headers: _headers(token), body: jsonEncode(body))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'rollbackModel');
      if (data['success'] == true) return data;
      throw ApiException(data['message']?.toString() ?? 'فشل الـ rollback');
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('rollbackModel', e);
      throw ApiException('تعذّر تنفيذ الـ rollback: $e');
    }
  }

  // ══════════════════════════════════════════
  // DB Views APIs
  // ══════════════════════════════════════════

  /// GET /api/db/patients/
  static Future<List<Map<String, dynamic>>> getDbPatients(String token) async {
    final url = '$baseUrl/db/patients/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getDbPatients');
      if (data['success'] == true) {
        return (data['data'] as List).cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      _logErr('getDbPatients', e);
      return [];
    }
  }

  /// GET /api/db/predictions/
  static Future<List<Map<String, dynamic>>> getDbPredictions(String token) async {
    final url = '$baseUrl/db/predictions/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getDbPredictions');
      if (data['success'] == true) {
        return (data['data'] as List).cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      _logErr('getDbPredictions', e);
      return [];
    }
  }

  /// GET /api/db/counts/
  static Future<Map<String, int>> getDbCounts(String token) async {
    final url = '$baseUrl/db/counts/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kShortTimeout);
      _logRes(res);
      final data = _parseJson(res, 'getDbCounts');
      if (data['success'] == true) {
        return {
          'total_patients': (data['total_patients'] as num?)?.toInt() ?? 0,
          'total_predictions': (data['total_predictions'] as num?)?.toInt() ?? 0,
        };
      }
      return {'total_patients': 0, 'total_predictions': 0};
    } catch (e) {
      _logErr('getDbCounts', e);
      return {'total_patients': 0, 'total_predictions': 0};
    }
  }

  /// GET /api/db/patients/search/?q=...
  static Future<List<Map<String, dynamic>>> dbSearchPatients(String query, String token) async {
    final url = '$baseUrl/db/patients/search/?q=${Uri.encodeQueryComponent(query)}';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: _headers(token))
          .timeout(_kTimeout);
      _logRes(res);
      final data = _parseJson(res, 'dbSearchPatients');
      if (data['success'] == true) {
        return (data['data'] as List).cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      _logErr('dbSearchPatients', e);
      return [];
    }
  }

  // ══════════════════════════════════════════
  // Health Check
  // ══════════════════════════════════════════

  /// GET /api/health/
  static Future<bool> healthCheck() async {
    final url = '$baseUrl/health/';
    _logReq('GET', url);
    try {
      final res = await http
          .get(Uri.parse(url), headers: {'Accept': 'application/json'})
          .timeout(_kShortTimeout);
      _logRes(res);
      final data = _parseJson(res, 'healthCheck');
      final ok = data['success'] == true;
      _log('healthCheck', ok ? '✅ online' : '⚠️ success=false');
      return ok;
    } catch (e) {
      _logErr('healthCheck', e);
      return false;
    }
  }

  // ══════════════════════════════════════════
  // Legacy: predictStroke
  // ══════════════════════════════════════════
  static Future<Map<String, dynamic>> predictStroke({
    required String token,
    required String name,
    required int age,
    required String gender,
    required int hypertension,
    required int heartDisease,
    required String everMarried,
    required String workType,
    required String residenceType,
    required double avgGlucoseLevel,
    required double bmi,
    required String smokingStatus,
  }) async {
    final url = '$baseUrl/predict/';

    final body = {
      'full_name': name,
      'age': age,
      'sex': gender,
      'bmi': bmi,
      'smoking': (smokingStatus == 'smokes') ? 'Yes' : 'No',
      'heartdisease': heartDisease == 1 ? 'Yes' : 'No',
      'diabetic': 'No',
      'kidneydisease': 'No',
      'diffwalking': age > 65 ? 'Yes' : 'No',
      'genhealth': (hypertension == 1 || heartDisease == 1) ? 'Fair' : 'Good',
      'sleeptime': 7.0,
      'physicalhealth': 0,
      'mentalhealth': 0,
    };

    _logReq('POST', url, body: body);
    try {
      final res = await http
          .post(Uri.parse(url), headers: _headers(token), body: jsonEncode(body))
          .timeout(const Duration(seconds: 45));
      _logRes(res);
      final data = _parseJson(res, 'predictStroke');
      if (res.statusCode == 200 || res.statusCode == 201 || data['success'] == true) {
        return data;
      }
      throw ApiException(
        data['message']?.toString() ?? data['detail']?.toString() ?? 'فشل التوقع',
        statusCode: res.statusCode,
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      _logErr('predictStroke', e);
      throw ApiException('تعذّر الاتصال بالخادم: $e');
    }
  }
}