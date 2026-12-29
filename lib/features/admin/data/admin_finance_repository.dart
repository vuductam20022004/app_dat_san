import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/errors/api_exception.dart';
import 'admin_token_storage.dart';

/// Repository cho Cổng Kế toán / Admin Sàn (`/api/admin/*`).
class AdminFinanceRepository {
  AdminFinanceRepository({http.Client? httpClient, String? baseUrl})
    : _http = httpClient ?? http.Client(),
      _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _http;
  final String _baseUrl;

  Future<AdminSession> login({
    required String email,
    required String password,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/auth/login',
      auth: false,
      body: {'email': email.trim(), 'password': password},
    );
    final map = Map<String, dynamic>.from(data as Map);
    final session = AdminSession(
      id: (map['adminId'] as num?)?.toInt() ?? 0,
      email: (map['email'] ?? email).toString(),
      fullName: (map['fullName'] ?? 'Admin Sàn').toString(),
      token: (map['token'] ?? '').toString(),
    );
    await AdminTokenStorage.save(session);
    return session;
  }

  Future<void> logout() => AdminTokenStorage.clear();

  Future<Map<String, dynamic>> fetchSummary() async {
    final data = await _request('GET', '/api/admin/finance/summary');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<List<Map<String, dynamic>>> fetchBatches() async {
    final data = await _request('GET', '/api/admin/settlements/batches');
    return _asMapList(data);
  }

  Future<Map<String, dynamic>> runSettlementNow({
    bool forceReleaseAll = false,
    bool? autoDisburse,
  }) async {
    final query = <String, String>{
      'forceReleaseAll': forceReleaseAll.toString(),
    };
    if (autoDisburse != null) {
      query['autoDisburse'] = autoDisburse.toString();
    }
    final data = await _request(
      'POST',
      '/api/admin/settlements/run-now',
      query: query,
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<List<Map<String, dynamic>>> fetchPayouts({String? status}) async {
    final query =
        status != null && status.isNotEmpty && status != 'ALL'
            ? {'status': status}
            : null;
    final data = await _request('GET', '/api/admin/payouts', query: query);
    return _asMapList(data);
  }

  Future<Map<String, dynamic>> completePayout(
    int payoutId, {
    required String bankTransferRef,
    String? adminNote,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/payouts/$payoutId/complete',
      body: {
        'bankTransferRef': bankTransferRef.trim(),
        'adminNote': adminNote ?? '',
      },
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> rejectPayout(
    int payoutId, {
    required String reason,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/payouts/$payoutId/reject',
      body: {'reason': reason.trim()},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<List<Map<String, dynamic>>> fetchRefunds({int page = 0}) async {
    final data = await _request(
      'GET',
      '/api/admin/refunds',
      query: {'page': '$page'},
    );
    return _asMapList(data);
  }

  Future<Map<String, dynamic>> refundDetail(int bookingId) async =>
      Map<String, dynamic>.from(
        await _request('GET', '/api/admin/refunds/$bookingId') as Map,
      );
  Future<void> claimRefund(int bookingId) async {
    await _request('POST', '/api/admin/refunds/$bookingId/claim');
  }

  Future<void> requestRefundInfo(int bookingId, String note) async {
    await _request(
      'POST',
      '/api/admin/refunds/$bookingId/needs-info',
      body: {'note': note},
    );
  }

  Future<List<Map<String, dynamic>>> recurringDiscounts() async =>
      _asMapList(await _request('GET', '/api/admin/recurring-discounts'));
  Future<void> updateRecurringDiscount(int clubId, int percent) async {
    await _request(
      'PUT',
      '/api/admin/recurring-discounts/$clubId',
      body: {'discountPercent': percent},
    );
  }

  Future<Map<String, dynamic>> completeRefund(
    int bookingId, {
    String? bankTransferRef,
    String? note,
  }) async {
    final data = await _request(
      'POST',
      '/api/admin/refunds/$bookingId/complete',
      body: {'bankTransferRef': bankTransferRef ?? '', 'note': note ?? ''},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = true,
  }) async {
    final uri = Uri.parse('$_baseUrl$path').replace(
      queryParameters: query != null && query.isNotEmpty ? query : null,
    );
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
    };
    if (auth) {
      final token = await AdminTokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    late http.Response res;
    if (method == 'GET') {
      res = await _http
          .get(uri, headers: headers)
          .timeout(AppConfig.apiTimeout);
    } else if (method == 'PUT') {
      res = await _http
          .put(
            uri,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(AppConfig.apiTimeout);
    } else {
      res = await _http
          .post(
            uri,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(AppConfig.apiTimeout);
    }
    final text = utf8.decode(res.bodyBytes);
    dynamic decoded;
    if (text.isNotEmpty) {
      try {
        decoded = jsonDecode(text);
      } catch (_) {
        decoded = text;
      }
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg =
          (decoded is Map && decoded['message'] != null)
              ? decoded['message'].toString()
              : 'Yêu cầu thất bại (${res.statusCode})';
      throw ApiException(statusCode: res.statusCode, message: msg);
    }
    return decoded;
  }

  List<Map<String, dynamic>> _asMapList(dynamic data) {
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
}
