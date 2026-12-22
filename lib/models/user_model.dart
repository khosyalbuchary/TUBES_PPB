/// Peran pengguna resmi pada portal SiKekar BKK Cilacap.
enum UserRole {
  peserta,
  petugas;

  String get label => switch (this) {
        UserRole.peserta => 'Peserta Skrining',
        UserRole.petugas => 'Petugas BKK',
      };

  String get shortLabel => switch (this) {
        UserRole.peserta => 'Peserta',
        UserRole.petugas => 'Petugas',
      };

  String get homeRoute => switch (this) {
        UserRole.peserta => '/peserta',
        UserRole.petugas => '/petugas',
      };

  static UserRole fromString(String? value) {
    return value == 'petugas' ? UserRole.petugas : UserRole.peserta;
  }
}

/// Model akun pengguna terverifikasi (disimpan di TokenStorage sebagai JSON).
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.nikOrPassport,
    required this.phone,
    required this.activePosCode,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String nikOrPassport;
  final String phone;
  final String activePosCode;
  final DateTime createdAt;

  String get maskedNikOrPassport {
    if (nikOrPassport.length <= 6) return nikOrPassport;
    final start = nikOrPassport.substring(0, 4);
    final end = nikOrPassport.substring(nikOrPassport.length - 3);
    return '$start••••••$end';
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    String? nikOrPassport,
    String? phone,
    String? activePosCode,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      nikOrPassport: nikOrPassport ?? this.nikOrPassport,
      phone: phone ?? this.phone,
      activePosCode: activePosCode ?? this.activePosCode,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.name,
      'nikOrPassport': nikOrPassport,
      'phone': phone,
      'activePosCode': activePosCode,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? 'usr-001',
      name: json['name'] as String? ?? 'Pengguna SiKekar',
      email: json['email'] as String? ?? '',
      role: UserRole.fromString(json['role'] as String?),
      nikOrPassport: json['nikOrPassport'] as String? ?? '-',
      phone: json['phone'] as String? ?? '-',
      activePosCode: json['activePosCode'] as String? ?? 'POS-01',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
