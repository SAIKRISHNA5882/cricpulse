import 'dart:async';
import 'dart:ui';

import 'package:cricpulse/app.dart';
import 'package:cricpulse/data/repositories/cricket_repository.dart';
import 'package:cricpulse/data/seed/seed_data.dart';
import 'package:cricpulse/domain/models/ball_event.dart';
import 'package:cricpulse/domain/models/match_models.dart';
import 'package:cricpulse/domain/models/team_player.dart';
import 'package:cricpulse/domain/models/tournament_models.dart';
import 'package:cricpulse/presentation/providers/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryRepo implements CricketRepository {
  _InMemoryRepo() : _bundle = SeedData.createInitialBundle();

  final CricPulseDataBundle _bundle;

  @override
  Future<CricPulseDataBundle> loadAll() async => _bundle;

  @override
  Future<void> lockMatchSignOff({
    required String matchId,
    required String captainASignature,
    required String captainBSignature,
    required String umpireSignature,
  }) async {}

  @override
  Future<List<String>> pushBallEventsBatch(List<BallEvent> events) async =>
      events.map((e) => e.eventUuid).toList();

  @override
  Future<void> saveBallEvent(BallEvent event) async {}

  @override
  Future<void> saveInnings(InningsRecord innings) async {}

  @override
  Future<void> saveMatch(CricketMatch match) async {}

  @override
  Future<void> saveTeam(Team team) async {}

  @override
  Future<void> saveTournament(Tournament tournament) async {}

  @override
  Stream<BallEvent> watchLiveBallEvents(String matchId) => const Stream.empty();
}

void main() {
  testWidgets('CricPulseApp boots into HomeScreen with seeded matches', (tester) async {
    tester.view.physicalSize = const Size(1280, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cricketRepositoryProvider.overrideWithValue(_InMemoryRepo()),
          pendingSyncCountProvider.overrideWith((ref) => Stream.value(0)),
        ],
        child: const CricPulseApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('CricPulse'), findsWidgets);
    expect(find.text('Quick Match'), findsWidgets);
    expect(find.text('Tournaments'), findsOneWidget);
    expect(find.text('Live Now'), findsOneWidget);
  });
}
