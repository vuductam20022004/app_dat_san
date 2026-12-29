import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'web_env.dart';

/// Lý do không lấy được vị trí. Mỗi nhánh cần một cách xử lý khác nhau ở UI,
/// nên tách rõ thay vì trả về một `null` chung không nói lên điều gì.
enum LocationFailure {
  /// Người dùng vừa từ chối. Lần sau hỏi lại được.
  denied,

  /// Từ chối vĩnh viễn (hoặc bị chặn bởi chính sách thiết bị).
  /// Hỏi lại cũng không hiện hộp thoại nữa — phải mở Cài đặt.
  deniedForever,

  /// GPS / dịch vụ vị trí của máy đang tắt.
  serviceDisabled,

  /// Có quyền nhưng không lấy được toạ độ trong thời gian chờ.
  /// Hay gặp trong nhà hoặc trên emulator chưa set vị trí.
  timeout,

  /// Trình duyệt đã cấp quyền nhưng thiết bị/Windows không trả về tọa độ.
  unavailable,

  /// Trình duyệt chạy qua HTTP không an toàn (không phải localhost/HTTPS).
  insecureContext,

  unknown,
}

/// Kết quả lấy vị trí: hoặc có toạ độ, hoặc có lý do thất bại.
class LocationResult {
  const LocationResult.success(
    this.latitude,
    this.longitude, {
    this.approximateLabel,
  }) : failure = null;

  const LocationResult.failed(this.failure)
      : latitude = null,
        longitude = null,
        approximateLabel = null;

  final double? latitude;
  final double? longitude;
  final LocationFailure? failure;
  final String? approximateLabel;

  bool get ok => latitude != null && longitude != null;

  /// Câu hiển thị cho người dùng. Cố tình KHÔNG dùng từ kỹ thuật.
  String get thongDiep {
    switch (failure) {
      case LocationFailure.denied:
        return 'Bạn chưa cho phép truy cập vị trí.';
      case LocationFailure.deniedForever:
        return 'Quyền vị trí đang bị tắt. Hãy bật trong Cài đặt để xem sân gần bạn.';
      case LocationFailure.serviceDisabled:
        return 'Dịch vụ vị trí của máy đang tắt. Hãy bật rồi thử lại.';
      case LocationFailure.timeout:
        return 'Chưa lấy được vị trí. Thử ra chỗ thoáng hoặc thử lại sau.';
      case LocationFailure.unavailable:
        return 'Trình duyệt đã có quyền nhưng thiết bị chưa trả về tọa độ (hãy kiểm tra dịch vụ Vị trí trên Windows hoặc chọn khu vực thủ công).';
      case LocationFailure.insecureContext:
        return 'Trình duyệt chỉ cho phép lấy vị trí trên HTTPS hoặc localhost/127.0.0.1.';
      case LocationFailure.unknown:
      case null:
        return 'Không lấy được vị trí của bạn.';
    }
  }
}

/// Lấy vị trí người dùng cho tính năng "Sân gần tôi".
///
/// Nguyên tắc:
///  - CHỈ xin quyền khi người dùng chủ động bấm "Sân gần tôi", không xin lúc
///    mở app — xin sớm thì tỉ lệ bị từ chối cao hơn nhiều;
///  - dùng [LocationAccuracy.low]: tìm sân gần không cần độ chính xác mét,
///    mà độ chính xác thấp thì lấy nhanh hơn và tốn ít pin hơn. Quyền
///    "Gần đúng" (approximate) trên Android 12+ cũng đủ dùng;
///  - thất bại thì trả [LocationResult.failed] chứ KHÔNG ném exception: gọi
///    bên ngoài luôn phải xử lý được trường hợp không có vị trí, vì đây là
///    chuyện bình thường chứ không phải lỗi lập trình.
class LocationService {
  LocationService({this.thoiGianCho = const Duration(seconds: 10)});

  /// Chờ bao lâu rồi bỏ. 10 giây là thoả hiệp: đủ cho lần định vị đầu, mà
  /// không để người dùng ngồi nhìn vòng xoay quá lâu.
  final Duration thoiGianCho;

  static final LocationService instance = LocationService();

  /// Vị trí lấy được gần nhất, để không gọi GPS mỗi lần vẽ lại màn hình.
  LocationResult? _cache;
  DateTime? _thoiDiemCache;
  String? _cachedLabel;

  /// Vị trí người dùng không đổi đáng kể trong vài phút, mà gọi GPS lại thì
  /// tốn pin và chậm.
  static const Duration _hanCache = Duration(minutes: 5);

  /// Vị trí đang được cache còn hiệu lực (trong 5 phút), không gọi lại GPS.
  LocationResult? get cachedLocation {
    if (_cache != null && _cache!.ok && _thoiDiemCache != null) {
      if (DateTime.now().difference(_thoiDiemCache!) < _hanCache) {
        return _cache;
      }
    }
    return null;
  }

  /// Tên khu vực nếu người dùng chọn thủ công và cache vẫn còn hiệu lực.
  String? get cachedAreaLabel => cachedLocation != null ? _cachedLabel : null;

  /// Xoá cache, dùng khi người dùng chủ động bấm làm mới.
  void xoaCache() {
    _cache = null;
    _thoiDiemCache = null;
    _cachedLabel = null;
  }

  /// Đặt vị trí thủ công (dùng khi máy tính bàn không có GPS hoặc tắt Location OS).
  void datViTriThuCong(double latitude, double longitude, {String? label}) {
    _cache = LocationResult.success(latitude, longitude);
    _thoiDiemCache = DateTime.now();
    _cachedLabel = label;
  }

  Future<LocationResult> layViTri({bool dungCache = true}) async {
    if (dungCache && _cache != null && _cache!.ok && _thoiDiemCache != null) {
      if (DateTime.now().difference(_thoiDiemCache!) < _hanCache) {
        return _cache!;
      }
    }

    final result = await _layViTriThat();

    // Chỉ cache khi thành công: cache một lần từ chối sẽ làm người dùng bật
    // quyền xong vẫn thấy báo lỗi cũ.
    if (result.ok) {
      _cache = result;
      _thoiDiemCache = DateTime.now();
      _cachedLabel = result.approximateLabel;
    }
    return result;
  }

  Future<LocationResult> _layViTriThat() async {
    if (kIsWeb) {
      return _layViTriWeb();
    }
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.failed(LocationFailure.serviceDisabled);
      }

      var quyen = await Geolocator.checkPermission();
      if (quyen == LocationPermission.denied) {
        quyen = await Geolocator.requestPermission();
      }
      if (quyen == LocationPermission.deniedForever) {
        return const LocationResult.failed(LocationFailure.deniedForever);
      }
      if (quyen == LocationPermission.denied) {
        return const LocationResult.failed(LocationFailure.denied);
      }

      final viTri = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: thoiGianCho,
        ),
      );
      return LocationResult.success(viTri.latitude, viTri.longitude);
    } on TimeoutException {
      final lastKnown = await _thuLayViTriCu();
      if (lastKnown != null) return lastKnown;
      return const LocationResult.failed(LocationFailure.timeout);
    } on LocationServiceDisabledException {
      return const LocationResult.failed(LocationFailure.serviceDisabled);
    } on PermissionDeniedException {
      return const LocationResult.failed(LocationFailure.denied);
    } catch (e) {
      debugPrint('[LocationService] Loi khong mong doi: $e');
      return const LocationResult.failed(LocationFailure.unknown);
    }
  }

  Future<LocationResult?> _thuLayViTriCu() async {
    if (kIsWeb) return null;
    try {
      final pos = await Geolocator.getLastKnownPosition();
      if (pos != null) {
        return LocationResult.success(pos.latitude, pos.longitude);
      }
    } catch (_) {}
    return null;
  }

  Future<LocationResult> _layViTriWeb() async {
    if (!isWebSecureContext) {
      return const LocationResult.failed(LocationFailure.insecureContext);
    }
    try {
      // Trên Web, chỉ checkPermission để chặn nhanh trường hợp deniedForever.
      // KHÔNG gọi requestPermission() riêng vì geolocator_web thực thi nó bằng
      // một lượt getCurrentPosition dư thừa và bỏ mất tọa độ (hay gây lỗi trên Chrome Desktop).
      final quyen = await Geolocator.checkPermission();
      if (quyen == LocationPermission.deniedForever) {
        return const LocationResult.failed(LocationFailure.deniedForever);
      }

      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: WebSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: const Duration(seconds: 8),
            maximumAge: const Duration(minutes: 5),
          ),
        );
        return LocationResult.success(pos.latitude, pos.longitude);
      } on PermissionDeniedException {
        return const LocationResult.failed(LocationFailure.denied);
      } catch (firstErr) {
        if (firstErr.toString().toLowerCase().contains('denied')) {
          return const LocationResult.failed(LocationFailure.denied);
        }
        debugPrint('[LocationService][Web] Lan 1 that bai: $firstErr');
        try {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: WebSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: const Duration(seconds: 6),
              maximumAge: const Duration(minutes: 10),
            ),
          );
          return LocationResult.success(pos.latitude, pos.longitude);
        } on PermissionDeniedException {
          return const LocationResult.failed(LocationFailure.denied);
        } catch (secondErr) {
          if (secondErr.toString().toLowerCase().contains('denied')) {
            return const LocationResult.failed(LocationFailure.denied);
          }
          debugPrint('[LocationService][Web] Lan 2 that bai: $secondErr');
          // Chrome Desktop trên Windows thường trả POSITION_UNAVAILABLE dù người dùng
          // đã bấm Cho phép (do Windows Location / Google Network Location Provider).
          // Khi người dùng KHÔNG từ chối quyền, tự động dự phòng theo IP ước lượng.
          final approx = await _layViTriWebTheoIp();
          if (approx != null) {
            return approx;
          }
          if (secondErr is TimeoutException ||
              secondErr.toString().toLowerCase().contains('timeout')) {
            return const LocationResult.failed(LocationFailure.timeout);
          }
          return const LocationResult.failed(LocationFailure.unavailable);
        }
      }
    } on PermissionDeniedException {
      return const LocationResult.failed(LocationFailure.denied);
    } catch (e) {
      debugPrint('[LocationService][Web] Loi lay vi tri: $e');
      final lower = e.toString().toLowerCase();
      if (lower.contains('denied')) {
        return const LocationResult.failed(LocationFailure.denied);
      }
      final approx = await _layViTriWebTheoIp();
      if (approx != null) {
        return approx;
      }
      if (lower.contains('timeout') || lower.contains('timed out')) {
        return const LocationResult.failed(LocationFailure.timeout);
      }
      return const LocationResult.failed(LocationFailure.unavailable);
    }
  }

  /// Dự phòng định vị ước lượng theo IP trên trình duyệt Desktop (chỉ chạy khi
  /// người dùng đã cấp quyền nhưng Chrome/Windows trả POSITION_UNAVAILABLE).
  Future<LocationResult?> _layViTriWebTheoIp() async {
    final endpoints = <Uri>[
      Uri.parse('https://get.geojs.io/v1/ip/geo.json'),
      Uri.parse('https://ipwho.is/'),
    ];
    for (final uri in endpoints) {
      try {
        final resp = await http.get(uri).timeout(const Duration(seconds: 5));
        if (resp.statusCode != 200) continue;
        final data = jsonDecode(resp.body);
        if (data is! Map<String, dynamic>) continue;
        if (data['success'] == false) continue;
        final lat = double.tryParse('${data['latitude']}');
        final lng = double.tryParse('${data['longitude']}');
        if (lat == null || lng == null) continue;
        final city = (data['city'] ?? data['region'] ?? '').toString().trim();
        final label = city.isNotEmpty
            ? 'Vị trí ước lượng theo IP ($city)'
            : 'Vị trí ước lượng theo IP';
        return LocationResult.success(lat, lng, approximateLabel: label);
      } catch (e) {
        debugPrint('[LocationService][Web] IP fallback ($uri) that bai: $e');
      }
    }
    return null;
  }

  /// Mở phần cài đặt quyền của app — dùng cho nhánh [LocationFailure.deniedForever].
  Future<void> moCaiDatApp() => Geolocator.openAppSettings();

  /// Mở phần cài đặt vị trí của máy — dùng cho nhánh
  /// [LocationFailure.serviceDisabled].
  Future<void> moCaiDatViTri() => Geolocator.openLocationSettings();
}
