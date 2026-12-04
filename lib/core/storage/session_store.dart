import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Données de session persistées entre deux lancements de l'app.
class StoredSession {
  const StoredSession({required this.token, required this.userId, required this.fullName, required this.role});

  final String token;
  final int userId;
  final String fullName;
  final String role;
}

/// Le jeton JWT est conservé dans le stockage sécurisé de l'appareil ;
/// le reste (nom, rôle) dans les préférences.
class SessionStore {
  static const String _kToken = 'charge_token';
  static const String _kRole = 'charge_role';
  static const String _kName = 'charge_name';
  static const String _kUserId = 'charge_user_id';

  final FlutterSecureStorage _secure = const FlutterSecureStorage();

  Future<StoredSession?> read() async {
    try {
      final String? token = await _secure.read(key: _kToken);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? role = prefs.getString(_kRole);
      final String? name = prefs.getString(_kName);
      final int? userId = prefs.getInt(_kUserId);
      if (token == null || token.isEmpty || role == null || name == null || userId == null) {
        return null;
      }
      return StoredSession(token: token, userId: userId, fullName: name, role: role);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(StoredSession session) async {
    try {
      await _secure.write(key: _kToken, value: session.token);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kRole, session.role);
      await prefs.setString(_kName, session.fullName);
      await prefs.setInt(_kUserId, session.userId);
    } catch (_) {
      // Stockage indisponible : la session reste valable tant que l'app est ouverte.
    }
  }

  Future<void> clear() async {
    try {
      await _secure.delete(key: _kToken);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kRole);
      await prefs.remove(_kName);
      await prefs.remove(_kUserId);
    } catch (_) {
      // Rien à faire.
    }
  }
}
