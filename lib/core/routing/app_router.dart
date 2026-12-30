import 'package:go_router/go_router.dart';

import '../../presentation/screens/about_screen.dart';
import '../../presentation/screens/auth_screen.dart';
import '../../presentation/screens/home_screen.dart';
import '../../presentation/screens/match_center_screen.dart';
import '../../presentation/screens/obs_overlay_screen.dart';
import '../../presentation/screens/player_stats_screen.dart';
import '../../presentation/screens/profile_screen.dart';
import '../../presentation/screens/quick_match_screen.dart';
import '../../presentation/screens/rules_guide_screen.dart';
import '../../presentation/screens/scorer_console_screen.dart';
import '../../presentation/screens/tournament_hub_screen.dart';
import '../../presentation/screens/tournament_wizard_screen.dart';
import '../../presentation/widgets/require_auth_gate.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'home',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/auth',
      name: 'auth',
      builder: (context, state) => AuthScreen(
        redirectTo: state.uri.queryParameters['next'],
      ),
    ),
    GoRoute(
      path: '/profile',
      name: 'profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/about',
      name: 'about',
      builder: (context, state) => const AboutScreen(),
    ),
    GoRoute(
      path: '/rules',
      name: 'rules',
      builder: (context, state) => const RulesGuideScreen(),
    ),
    GoRoute(
      path: '/quick-match',
      name: 'quick-match',
      builder: (context, state) => const RequireAuthGate(
        redirectTo: '/quick-match',
        reasonMessage:
            'Login Required: Please sign in with your Email & Password to create a new match.',
        child: QuickMatchScreen(),
      ),
    ),
    GoRoute(
      path: '/tournament/new',
      name: 'tournament-new',
      builder: (context, state) => const RequireAuthGate(
        redirectTo: '/tournament/new',
        reasonMessage:
            'Login Required: Please sign in with your Email & Password to create a new tournament.',
        child: TournamentWizardScreen(),
      ),
    ),
    GoRoute(
      path: '/score/:matchId',
      name: 'score',
      builder: (context, state) {
        final matchId = state.pathParameters['matchId']!;
        return RequireAuthGate(
          redirectTo: '/score/$matchId',
          reasonMessage:
              'Login Required: Please sign in with your Email & Password to score this match live.',
          child: ScorerConsoleScreen(matchId: matchId),
        );
      },
    ),
    GoRoute(
      path: '/match/:matchId',
      name: 'match',
      builder: (context, state) => MatchCenterScreen(
        matchId: state.pathParameters['matchId']!,
      ),
    ),
    GoRoute(
      path: '/tournament/:tournamentId',
      name: 'tournament',
      builder: (context, state) => TournamentHubScreen(
        tournamentId: state.pathParameters['tournamentId']!,
      ),
    ),
    GoRoute(
      path: '/player/:playerId',
      name: 'player',
      builder: (context, state) => PlayerStatsScreen(
        playerId: state.pathParameters['playerId']!,
      ),
    ),
    GoRoute(
      path: '/overlay/:matchId',
      name: 'overlay',
      builder: (context, state) => ObsOverlayScreen(
        matchId: state.pathParameters['matchId']!,
        chromaKey: state.uri.queryParameters['chroma'] == '1',
      ),
    ),
  ],
);
