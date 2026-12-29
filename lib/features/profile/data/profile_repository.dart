import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import 'models/user.dart';

/// Thông tin người dùng đang đăng nhập. Đổi tên từ `ProfileRepository`.
///
/// Header `Authorization: Bearer <token>` do [ApiClient] tự gắn, nên file này
/// không còn đụng tới SharedPreferences nữa.
class ProfileRepository {
  ProfileRepository({ApiClient? apiClient}) : _api = apiClient ?? ApiClient.instance;

  final ApiClient _api;

  Future<User> fetchProfile() async {
    final data = await _api.get(ApiEndpoints.profile);
    return User.fromJson(data as Map<String, dynamic>);
  }

  /// Đẩy FCM token của thiết bị lên backend để nhận push notification.
  Future<void> updateFcmToken({required int userId, required String fcmToken}) async {
    await _api.put(
      ApiEndpoints.fcmToken(userId),
      body: {'fcmToken': fcmToken},
    );
  }

  Future<User> updateProfile({
    required String fullName,
    String? phone,
    String? diaChi,
    double? skillLevel,
    String? preferredHand,
    String? bio,
  }) async {
    final data = await _api.put(
      ApiEndpoints.profile,
      body: {
        'fullName': fullName,
        if (phone != null) 'phone': phone,
        if (diaChi != null) 'diaChi': diaChi,
        if (skillLevel != null) 'skillLevel': skillLevel,
        if (preferredHand != null) 'preferredHand': preferredHand,
        if (bio != null) 'bio': bio,
      },
    );
    return User.fromJson(data as Map<String, dynamic>);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.put(
      ApiEndpoints.changePassword,
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }
}
