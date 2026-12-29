import '../../../core/network/api_client.dart';

class RefundRepository {
  RefundRepository({ApiClient? apiClient})
    : _api = apiClient ?? ApiClient.instance;
  final ApiClient _api;
  Future<Map<String, dynamic>> detail(int bookingId) async =>
      Map<String, dynamic>.from(
        await _api.get(
              '/api/refund-requests/bookings/$bookingId',
              logResponseBody: false,
            )
            as Map,
      );
  Future<void> updateBank(int bookingId, Map<String, String> bank) async {
    await _api.putPrivate(
      '/api/refund-requests/bookings/$bookingId/bank-details',
      body: bank,
    );
  }
}
