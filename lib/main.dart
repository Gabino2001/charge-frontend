import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/config/env.dart';
import 'core/storage/session_store.dart';
import 'data/repositories/charge_api.dart';
import 'state/auth_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  Intl.defaultLocale = 'fr_FR';

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF1C1F24),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  final AuthController auth = AuthController(store: SessionStore());
  final ApiClient client = ApiClient(
    baseUrl: Env.apiUrl,
    tokenProvider: () => auth.token,
    onUnauthorized: auth.handleUnauthorized,
  );
  final ChargeApi api = ChargeApi(client);
  auth.attach(api);
  await auth.restore();

  runApp(ChargeApp(auth: auth, api: api));
}
