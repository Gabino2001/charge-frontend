import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/charge_api.dart';
import 'state/auth_controller.dart';
import 'state/notifications_controller.dart';
import 'state/player_session_controller.dart';
import 'state/toast.dart';

class ChargeApp extends StatefulWidget {
  const ChargeApp({super.key, required this.auth, required this.api});

  final AuthController auth;
  final ChargeApi api;

  @override
  State<ChargeApp> createState() => _ChargeAppState();
}

class _ChargeAppState extends State<ChargeApp> {
  late final GoRouter _router = buildRouter(widget.auth);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _Providers(
      auth: widget.auth,
      api: widget.api,
      child: MaterialApp.router(
        title: 'CHARGE.',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        routerConfig: _router,
        scaffoldMessengerKey: AppToast.messengerKey,
        locale: const Locale('fr', 'FR'),
        supportedLocales: const <Locale>[Locale('fr', 'FR'), Locale('en', 'US')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}

class _Providers extends StatelessWidget {
  const _Providers({required this.auth, required this.api, required this.child});

  final AuthController auth;
  final ChargeApi api;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ChargeApi>.value(value: api),
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<PlayerSessionController>(create: (BuildContext _) => PlayerSessionController(api)),
        ChangeNotifierProvider<NotificationsController>(create: (BuildContext _) => NotificationsController(api)),
      ],
      child: child,
    );
  }
}
