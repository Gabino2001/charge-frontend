import 'package:flutter/foundation.dart';

import '../core/storage/session_store.dart';
import '../data/models/auth.dart';
import '../data/repositories/charge_api.dart';

/// Session de l'utilisateur connecté (jeton, rôle, nom). Le routeur l'écoute pour rediriger.
class AuthController extends ChangeNotifier {
  AuthController({required SessionStore store}) : _store = store;

  final SessionStore _store;
  late ChargeApi _api;

  bool _initialized = false;
  String? _token;
  int? _userId;
  String? _fullName;
  UserRole? _role;
  bool _sessionExpired = false;

  bool get initialized => _initialized;
  String? get token => _token;
  int? get userId => _userId;
  String get fullName => _fullName ?? '';
  UserRole? get role => _role;
  bool get isAuthenticated => _token != null && _role != null;
  bool get isCoach => _role == UserRole.coach;

  /// Vrai si la dernière déconnexion vient d'un jeton expiré (affiche un message sur l'écran de connexion).
  bool get sessionExpired => _sessionExpired;

  void attach(ChargeApi api) => _api = api;

  /// Charge la session sauvegardée au lancement.
  Future<void> restore() async {
    final StoredSession? s = await _store.read();
    if (s != null) {
      _token = s.token;
      _userId = s.userId;
      _fullName = s.fullName;
      _role = UserRole.fromApi(s.role);
    }
    _initialized = true;
    notifyListeners();
  }

  Future<UserRole> login(String email, String password) async {
    final AuthResponse r = await _api.login(email.trim(), password);
    await _apply(r);
    return r.role;
  }

  Future<UserRole> register(String fullName, String email, String password) async {
    final AuthResponse r = await _api.register(fullName.trim(), email.trim(), password);
    await _apply(r);
    return r.role;
  }

  Future<void> _apply(AuthResponse r) async {
    _token = r.token;
    _userId = r.userId;
    _fullName = r.fullName;
    _role = r.role;
    _sessionExpired = false;
    await _store.write(StoredSession(token: r.token, userId: r.userId, fullName: r.fullName, role: r.role.api));
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    _userId = null;
    _fullName = null;
    _role = null;
    await _store.clear();
    notifyListeners();
  }

  /// Appelé par le client HTTP quand le serveur répond 401 alors qu'on était connecté.
  void handleUnauthorized() {
    if (_token == null) return;
    _sessionExpired = true;
    logout();
  }

  void clearExpiredFlag() {
    _sessionExpired = false;
  }
}
