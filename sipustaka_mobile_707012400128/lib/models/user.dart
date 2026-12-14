// ============================================================
// MODEL USER (API + SQLITE)
// ============================================================

class User {
  final int id;
  final String name;
  final String email;

  User({required this.id, required this.name, required this.email});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: int.parse(json['id'].toString()),
      name: json['name'] ?? '',
      email: json['email'] ?? '',
    );
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: int.parse((map['user_id'] ?? map['id']).toString()),
      name: (map['name'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': id,
      'name': name,
      'email': email,
    };
  }
}
