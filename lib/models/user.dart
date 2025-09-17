



class User {
  final int id;
  final String fullName;
  final String phone;
  final String email;
  final String diaChi;

  User({required this.id, required this.fullName, required this.phone,required this.email, required this.diaChi});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      phone: json['phone'],
      email: json['email'],
      diaChi: json['diaChi'],
      fullName: json['name'],
    );
  }
}
