import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/program.dart';
import '../../state/auth_controller.dart';
import '../../ui/screens/account/change_password_screen.dart';
import '../../ui/screens/account/profile_screen.dart';
import '../../ui/screens/auth/forgot_password_screen.dart';
import '../../ui/screens/auth/login_screen.dart';
import '../../ui/screens/auth/register_screen.dart';
import '../../ui/screens/coach/coach_shell.dart';
import '../../ui/screens/coach/notifications_screen.dart';
import '../../ui/screens/coach/player_detail_screen.dart';
import '../../ui/screens/coach/program_editor_screen.dart';
import '../../ui/screens/coach/programs_screen.dart';
import '../../ui/screens/coach/roster_screen.dart';
import '../../ui/screens/landing/landing_screen.dart';
import '../../ui/screens/player/block_screen.dart';
import '../../ui/screens/player/player_fiche_screen.dart';
import '../../ui/screens/player/player_history_screen.dart';
import '../../ui/screens/player/player_shell.dart';
import '../../ui/screens/player/session_screen.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

const Set<String> _publicRoutes = <String>{'/', '/login', '/register', '/forgot', '/reset-password'};

/// Routes de l'app. Les redirections suivent l'état d'authentification et le rôle (préparateur / joueur).
GoRouter buildRouter(AuthController auth) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (BuildContext context, GoRouterState state) {
      final String loc = state.matchedLocation;
      if (!auth.isAuthenticated) {
        return _publicRoutes.contains(loc) ? null : '/login';
      }
      final String home = auth.isCoach ? '/coach' : '/player';
      if (_publicRoutes.contains(loc)) return home;
      if (loc.startsWith('/coach') && !auth.isCoach) return home;
      if (loc.startsWith('/player') && auth.isCoach) return home;
      return null;
    },
    routes: <RouteBase>[
      GoRoute(path: '/', builder: (BuildContext c, GoRouterState s) => const LandingScreen()),
      GoRoute(path: '/login', builder: (BuildContext c, GoRouterState s) => const LoginScreen()),
      GoRoute(path: '/register', builder: (BuildContext c, GoRouterState s) => const RegisterScreen()),
      GoRoute(path: '/forgot', builder: (BuildContext c, GoRouterState s) => const ForgotPasswordScreen()),
      // Lien reçu par email : /reset-password?token=...
      GoRoute(
        path: '/reset-password',
        builder: (BuildContext c, GoRouterState s) => ForgotPasswordScreen(initialToken: s.uri.queryParameters['token']),
      ),
      GoRoute(
        path: '/account/password',
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext c, GoRouterState s) => const ChangePasswordScreen(),
      ),

      // ------------------------------------------------------------ Préparateur
      StatefulShellRoute.indexedStack(
        builder: (BuildContext c, GoRouterState s, StatefulNavigationShell shell) => CoachShell(navigationShell: shell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/coach',
                builder: (BuildContext c, GoRouterState s) => const RosterScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'players/:id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (BuildContext c, GoRouterState s) => PlayerDetailScreen(playerId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0),
                  ),
                  GoRoute(
                    path: 'notifications',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (BuildContext c, GoRouterState s) => const NotificationsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/coach/programs',
                builder: (BuildContext c, GoRouterState s) => const ProgramsScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (BuildContext c, GoRouterState s) => ProgramEditorScreen(initial: s.extra is Program ? s.extra as Program : null),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/coach/account', builder: (BuildContext c, GoRouterState s) => const ProfileScreen()),
            ],
          ),
        ],
      ),

      // ------------------------------------------------------------ Joueur
      StatefulShellRoute.indexedStack(
        builder: (BuildContext c, GoRouterState s, StatefulNavigationShell shell) => PlayerShell(navigationShell: shell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/player',
                builder: (BuildContext c, GoRouterState s) => const SessionScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'block/:key',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (BuildContext c, GoRouterState s) => BlockScreen(blockKey: int.tryParse(s.pathParameters['key'] ?? '') ?? 0),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/player/fiche', builder: (BuildContext c, GoRouterState s) => const PlayerFicheScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/player/history', builder: (BuildContext c, GoRouterState s) => const PlayerHistoryScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/player/account', builder: (BuildContext c, GoRouterState s) => const ProfileScreen()),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (BuildContext context, GoRouterState state) => const LandingScreen(),
  );
}
