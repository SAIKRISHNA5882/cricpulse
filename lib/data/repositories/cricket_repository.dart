import '../../domain/models/ball_event.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/team_player.dart';
import '../../domain/models/tournament_models.dart';

/// Complete in-memory state bundle returned by [CricketRepository.loadAll].
class CricPulseDataBundle {
  const CricPulseDataBundle({
    required this.teams,
    required this.tournaments,
    required this.matches,
    required this.innings,
    required this.ballEvents,
  });

  final List<Team> teams;
  final List<Tournament> tournaments;
  final List<CricketMatch> matches;
  final List<InningsRecord> innings;
  final List<BallEvent> ballEvents;
}

/// Abstract repository decoupling domain/UI from MockLocalBackend vs Supabase.
abstract interface class CricketRepository {
  Future<CricPulseDataBundle> loadAll();
  Future<void> saveTeam(Team team);
  Future<void> saveTournament(Tournament tournament);
  Future<void> saveMatch(CricketMatch match);
  Future<void> saveInnings(InningsRecord innings);
  Future<void> saveBallEvent(BallEvent event);
  Future<List<String>> pushBallEventsBatch(List<BallEvent> events);
  Future<void> lockMatchSignOff({
    required String matchId,
    required String captainASignature,
    required String captainBSignature,
    required String umpireSignature,
  });
  Stream<BallEvent> watchLiveBallEvents(String matchId);
}
