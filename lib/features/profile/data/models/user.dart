/// Người dùng, map từ `GET /api/users/profile`.
class User {
  final int id;
  final String fullName;
  final String phone;
  final String email;
  final String diaChi;
  final double? skillLevel;
  final String? preferredHand;
  final String? bio;

  User({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.diaChi,
    this.skillLevel,
    this.preferredHand,
    this.bio,
  });

  /// CHÚ Ý: key của họ tên là **name** (không phải `fullName`), vì entity
  /// `User` phía backend có getter `getName()` trả về field `fullName`.
  ///
  /// Backend KHÔNG còn trả `matKhau` nữa (đã đánh dấu WRITE_ONLY), nên model
  /// này cũng không có field mật khẩu — đúng như trước.
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fullName: json['name']?.toString() ?? json['fullName']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      diaChi: json['diaChi']?.toString() ?? '',
      skillLevel: (json['skillLevel'] as num?)?.toDouble(),
      preferredHand: json['preferredHand']?.toString(),
      bio: json['bio']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': fullName,
        'phone': phone,
        'email': email,
        'diaChi': diaChi,
        if (skillLevel != null) 'skillLevel': skillLevel,
        if (preferredHand != null) 'preferredHand': preferredHand,
        if (bio != null) 'bio': bio,
      };

  @override
  String toString() => 'User($id, $fullName)';
}
