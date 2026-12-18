class UserModel {
  final int id;
  final String userId;
  final String name;
  final String email;
  final int hakAkses;
  final String authProvider;

  const UserModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.hakAkses,
    required this.authProvider,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: _intValue(
        json['id'] ?? json['userDbId'] ?? json['user_db_id'] ?? json['id_user'],
      ),
      userId: _stringValue(
        json['userId'] ?? json['user_id'] ?? json['username'],
      ),
      name: _stringValue(
        json['name'] ??
            json['full_name'] ??
            json['nama_lengkap'] ??
            json['nama'],
      ),
      email: _stringValue(json['email']),
      hakAkses: _intValue(json['hakAkses'] ?? json['hak_akses']),
      authProvider: _stringValue(
        json['authProvider'] ?? json['auth_provider'],
        fallback: 'local',
      ),
    );
  }

  static String _stringValue(Object? value, {String fallback = ''}) =>
      value == null ? fallback : value.toString();

  static int _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
