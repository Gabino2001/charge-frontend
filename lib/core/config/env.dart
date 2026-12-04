/// Configuration de l'application.
///
/// L'URL de l'API peut être surchargée à la compilation :
///   flutter run --dart-define=API_URL=http://10.0.2.2:8080
class Env {
  Env._();

  static const String apiUrl = String.fromEnvironment(
    'API_URL',
  defaultValue: 'http://localhost:8080',
  );
}
