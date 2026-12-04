import '../../core/utils/json_helpers.dart';

enum UserRole {
  coach,
  player;

  static UserRole? fromApi(String? v) {
    if (v == 'COACH') return UserRole.coach;
    if (v == 'PLAYER') return UserRole.player;
    return null;
  }

  String get api => this == UserRole.coach ? 'COACH' : 'PLAYER';
}

class AuthResponse {
  AuthResponse({required this.token, required this.userId, required this.fullName, required this.role});

  final String token;
  final int userId;
  final String fullName;
  final UserRole role;

  factory AuthResponse.fromJson(Map<String, dynamic> j) {
    return AuthResponse(
      token: asString(j['token']) ?? '',
      userId: asInt(j['userId']) ?? 0,
      fullName: asString(j['fullName']) ?? '',
      role: UserRole.fromApi(asString(j['role'])) ?? UserRole.player,
    );
  }
}
