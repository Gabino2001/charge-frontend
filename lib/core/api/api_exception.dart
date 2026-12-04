/// Erreur renvoyée par l'API (ou impossibilité de la joindre).
class ApiException implements Exception {
  ApiException(this.statusCode, this.message, {this.fieldErrors});

  /// Code HTTP, ou 0 si le serveur n'a pas pu être joint.
  final int statusCode;
  final String message;
  final Map<String, String>? fieldErrors;

  bool get isNetwork => statusCode == 0;
  bool get isUnauthorized => statusCode == 401;

  /// Message prêt à afficher : détaille les champs invalides s'il y en a.
  String get friendly {
    final Map<String, String>? errors = fieldErrors;
    if (errors != null && errors.isNotEmpty) {
      return errors.values.join('\n');
    }
    return message;
  }

  @override
  String toString() => friendly;
}
