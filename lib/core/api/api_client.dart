import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// Petit client HTTP JSON : ajoute le jeton, décode les réponses et traduit les erreurs.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.tokenProvider,
    this.onUnauthorized,
  });

  final String baseUrl;
  final String? Function() tokenProvider;

  /// Appelé quand le serveur répond 401 alors qu'on était authentifié (jeton expiré).
  void Function()? onUnauthorized;

  final http.Client _http = http.Client();

  static const Duration _timeout = Duration(seconds: 45);

  Future<dynamic> get(String path, {Map<String, String>? query}) => _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body, bool auth = true}) => _send('POST', path, body: body, auth: auth);

  Future<dynamic> put(String path, {Object? body}) => _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) => _send('PATCH', path, body: body);

  Future<dynamic> delete(String path, {Map<String, String>? query}) => _send('DELETE', path, query: query);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = true,
  }) async {
    Uri uri = Uri.parse('$baseUrl$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }

    final String? token = auth ? tokenProvider() : null;
    final Map<String, String> headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    final http.Request request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) {
      request.body = jsonEncode(body);
    }

    http.Response response;
    try {
      final http.StreamedResponse streamed = await _http.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException(0, 'Le serveur met trop de temps à répondre. Réessaie dans un instant.');
    } catch (_) {
      throw ApiException(0, 'Impossible de joindre le serveur. Vérifie ta connexion.');
    }

    final int code = response.statusCode;
    final String raw = utf8.decode(response.bodyBytes);

    if (code >= 200 && code < 300) {
      if (raw.trim().isEmpty) return null;
      try {
        return jsonDecode(raw);
      } catch (_) {
        return null;
      }
    }

    String message = 'Une erreur est survenue (code $code).';
    Map<String, String>? fieldErrors;
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final dynamic m = decoded['message'];
        if (m is String && m.isNotEmpty) message = m;
        final dynamic fe = decoded['fieldErrors'];
        if (fe is Map) {
          fieldErrors = fe.map((dynamic k, dynamic v) => MapEntry<String, String>('$k', '$v'));
        }
      }
    } catch (_) {
      // Corps non JSON : on garde le message générique.
    }

    if (code == 401 && token != null) {
      onUnauthorized?.call();
    }
    throw ApiException(code, message, fieldErrors: fieldErrors);
  }
}
