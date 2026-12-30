import '../models/ball_event.dart';
import '../models/match_models.dart';
import '../models/match_rules_config.dart';
import '../models/scorecard_models.dart';

class _MutableBatter {
  _MutableBatter(this.playerId);
  final String playerId;
  int runs = 0;
  int balls = 0;
  int fours = 0;
  int sixes = 0;
  bool isOut = false;
  bool isRetiredHurt = false;
  String dismissalText = 'not out';
}

class _MutableBowler {
  _MutableBowler(this.playerId);
  final String playerId;
  int legalBalls = 0;
  int maidens = 0;
  int runsConceded = 0;
  int wickets = 0;
  int wides = 0;
  int noBalls = 0;
  int dots = 0;
}

/// Pure, deterministic event-sourced projector.
/// Replays non-superseded [BallEvent]s to derive every scorecard statistic.
class ScorecardProjector {
  const ScorecardProjector._();

  static InningsSnapshot project({
    required InningsRecord innings,
    required MatchRulesConfig rules,
    required List<BallEvent> events,
    Map<String, String> playerNames = const {},
    int? revisedTargetRuns,
    int? revisedOversBalls,
  }) {
    final ballsPerOver = rules.ballsPerOver <= 0 ? 6 : rules.ballsPerOver;
    final effectiveMaxBalls =
        revisedOversBalls ?? (innings.maxBalls > 0 ? innings.maxBalls : rules.maxBallsPerInnings);
    final effectiveTarget = revisedTargetRuns ?? innings.targetRuns;

    String nameOf(String? id) {
      if (id == null) return 'Unknown';
      return playerNames[id] ?? id;
    }

    final activeEvents = events
        .where((e) => e.inningsId == innings.id && !e.isSuperseded)
        .toList()
      ..sort((a, b) => a.sequenceNo.compareTo(b.sequenceNo));

    final batterMap = <String, _MutableBatter>{};
    final batterOrder = <String>[];
    final bowlerMap = <String, _MutableBowler>{};
    final bowlerOrder = <String>[];
    final fowList = <FallOfWicket>[];
    final partnerships = <Partnership>[];
    final overSummaries = <OverSummary>[];
    final wagonShots = <WagonShot>[];
    final pitchDots = <PitchDot>[];
    final retiredHurtIds = <String>[];
    final dismissedIds = <String>{};

    _MutableBatter ensureBatter(String id) {
      return batterMap.putIfAbsent(id, () {
        batterOrder.add(id);
        return _MutableBatter(id);
      });
    }

    _MutableBowler ensureBowler(String id) {
      return bowlerMap.putIfAbsent(id, () {
        bowlerOrder.add(id);
        return _MutableBowler(id);
      });
    }

    String? strikerId = innings.openingStrikerId;
    String? nonStrikerId = innings.openingNonStrikerId;
    String? currentBowlerId = innings.openingBowlerId;
    String? previousOverBowlerId;

    if (strikerId != null) ensureBatter(strikerId);
    if (nonStrikerId != null) ensureBatter(nonStrikerId);
    if (currentBowlerId != null) ensureBowler(currentBowlerId);

    int totalRuns = 0;
    int wickets = 0;
    int legalBalls = 0;
    int widesTotal = 0;
    int noBallsTotal = 0;
    int byesTotal = 0;
    int legByesTotal = 0;
    int penaltiesTotal = 0;

    bool isFreeHitActive = false;
    bool needsNewBatter = false;
    bool needsNewBowler = false;

    // Partnership accumulator
    String pBat1 = strikerId ?? '';
    String pBat2 = nonStrikerId ?? '';
    int pRuns = 0;
    int pBalls = 0;
    int pBat1Runs = 0;
    int pBat2Runs = 0;
    int pExtras = 0;

    // Over accumulator
    var currentOverEvents = <BallEvent>[];
    int currentOverRuns = 0;
    int currentOverBowlerRuns = 0;
    int currentOverWickets = 0;
    int currentOverLegalBalls = 0;
    String currentOverBowlerId = currentBowlerId ?? '';

    void closePartnership() {
      if (pBat1.isEmpty && pBat2.isEmpty) return;
      if (pBalls > 0 || pRuns > 0 || partnerships.isEmpty) {
        partnerships.add(Partnership(
          batter1Id: pBat1,
          batter2Id: pBat2,
          runs: pRuns,
          balls: pBalls,
          batter1Runs: pBat1Runs,
          batter2Runs: pBat2Runs,
          extras: pExtras,
          isCurrent: false,
        ));
      }
      pRuns = 0;
      pBalls = 0;
      pBat1Runs = 0;
      pBat2Runs = 0;
      pExtras = 0;
    }

    void swapStrike() {
      final tmp = strikerId;
      strikerId = nonStrikerId;
      nonStrikerId = tmp;
    }

    String formatDismissal(BallEvent e) {
      final bowlerName = nameOf(e.bowlerId);
      final fielderName = e.fielderId != null ? nameOf(e.fielderId) : null;
      return switch (e.wicketType) {
        WicketType.bowled => 'b $bowlerName',
        WicketType.caught =>
          fielderName != null ? 'c $fielderName b $bowlerName' : 'c & b $bowlerName',
        WicketType.onePitchCatch =>
          fielderName != null ? '1p c $fielderName b $bowlerName' : '1p c b $bowlerName',
        WicketType.lbw => 'lbw b $bowlerName',
        WicketType.stumped =>
          fielderName != null ? 'st $fielderName b $bowlerName' : 'st b $bowlerName',
        WicketType.runOut =>
          fielderName != null ? 'run out ($fielderName)' : 'run out',
        WicketType.hitWicket => 'hit wkt b $bowlerName',
        WicketType.hitBallTwice => 'hit ball twice',
        WicketType.obstructingField => 'obstructing field',
        WicketType.timedOut => 'timed out',
        WicketType.retiredOut => 'retired out',
        WicketType.retiredHurt => 'retired hurt',
        WicketType.none => 'not out',
      };
    }

    for (final e in activeEvents) {
      // Handle explicit control events (Swap Strike / Retired Batter Returning)
      if (e.isManualStrikeSwap) {
        swapStrike();
        continue;
      }

      if (e.isRetireReturn) {
        final returningId = e.newBatterId ?? e.strikerId;
        retiredHurtIds.remove(returningId);
        final bat = ensureBatter(returningId);
        bat.isRetiredHurt = false;
        bat.dismissalText = 'not out';
        if (needsNewBatter || strikerId == null) {
          strikerId = returningId;
          needsNewBatter = false;
        } else {
          nonStrikerId = returningId;
        }
        pBat1 = strikerId ?? '';
        pBat2 = nonStrikerId ?? '';
        continue;
      }

      // Penalty event does not consume a ball or affect striker/bowler stats
      if (e.extraType == ExtraType.penalty) {
        if (e.penaltyToBatting) {
          totalRuns += e.extraRuns;
          penaltiesTotal += e.extraRuns;
          pRuns += e.extraRuns;
          pExtras += e.extraRuns;
        }
        currentOverEvents.add(e);
        continue;
      }

      // Sync active actors from event if first ball of match/over
      strikerId ??= e.strikerId;
      nonStrikerId ??= e.nonStrikerId;
      currentBowlerId = e.bowlerId;
      if (currentOverEvents.isEmpty) {
        currentOverBowlerId = e.bowlerId;
      }
      if (pBat1.isEmpty) pBat1 = strikerId!;
      if (pBat2.isEmpty) pBat2 = nonStrikerId ?? '';
      needsNewBowler = false;

      final striker = ensureBatter(e.strikerId);
      ensureBatter(e.nonStrikerId);
      final bowler = ensureBowler(e.bowlerId);

      // Accumulate team score & extras
      final ballTotal = e.runsOffBat + e.extraRuns;
      totalRuns += ballTotal;
      pRuns += ballTotal;
      currentOverRuns += ballTotal;

      final bowlerCharged = e.bowlerRunsConceded;
      bowler.runsConceded += bowlerCharged;
      currentOverBowlerRuns += bowlerCharged;

      int swapRunsBasis = e.runsOffBat;

      switch (e.extraType) {
        case ExtraType.wide:
          widesTotal += e.extraRuns;
          bowler.wides += 1;
          pExtras += e.extraRuns;
          // Runs run on a wide above penalty rotate strike
          swapRunsBasis = (e.extraRuns - rules.wideRuns).clamp(0, 99);
          break;
        case ExtraType.noBall:
          noBallsTotal += e.extraRuns;
          bowler.noBalls += 1;
          pExtras += e.extraRuns;
          striker.runs += e.runsOffBat;
          striker.balls += 1;
          if (e.runsOffBat == 4) striker.fours += 1;
          if (e.runsOffBat == 6) striker.sixes += 1;
          if (e.strikerId == pBat1) {
            pBat1Runs += e.runsOffBat;
          } else if (e.strikerId == pBat2) {
            pBat2Runs += e.runsOffBat;
          }
          swapRunsBasis = e.runsOffBat;
          break;
        case ExtraType.bye:
          byesTotal += e.extraRuns;
          pExtras += e.extraRuns;
          striker.balls += 1;
          swapRunsBasis = e.extraRuns;
          break;
        case ExtraType.legBye:
          legByesTotal += e.extraRuns;
          pExtras += e.extraRuns;
          striker.balls += 1;
          swapRunsBasis = e.extraRuns;
          break;
        case ExtraType.none:
          striker.runs += e.runsOffBat;
          striker.balls += 1;
          if (e.runsOffBat == 4) striker.fours += 1;
          if (e.runsOffBat == 6) striker.sixes += 1;
          if (e.runsOffBat == 0 && !e.wicketType.isDismissal) {
            bowler.dots += 1;
          }
          if (e.strikerId == pBat1) {
            pBat1Runs += e.runsOffBat;
          } else if (e.strikerId == pBat2) {
            pBat2Runs += e.runsOffBat;
          }
          swapRunsBasis = e.runsOffBat;
          break;
        case ExtraType.penalty:
          break;
      }

      // Track wagon wheel & pitch map coordinates
      if (e.wagonWheelX != null && e.wagonWheelY != null && e.extraType != ExtraType.wide) {
        wagonShots.add(WagonShot(
          x: e.wagonWheelX!,
          y: e.wagonWheelY!,
          runs: e.runsOffBat,
          batterId: e.strikerId,
          bowlerId: e.bowlerId,
          isWicket: e.wicketType.isDismissal,
        ));
      }
      if (e.pitchMapX != null && e.pitchMapY != null) {
        pitchDots.add(PitchDot(
          x: e.pitchMapX!,
          y: e.pitchMapY!,
          runs: e.runsOffBat,
          isWicket: e.wicketType.isDismissal,
          bowlerId: e.bowlerId,
        ));
      }

      // Determine legal delivery progression
      final countsAsLegal = switch (e.extraType) {
        ExtraType.wide => !rules.reballOnWide,
        ExtraType.noBall => !rules.reballOnNoBall,
        ExtraType.penalty => false,
        _ => e.isLegalDelivery,
      };

      if (countsAsLegal) {
        legalBalls += 1;
        bowler.legalBalls += 1;
        currentOverLegalBalls += 1;
        pBalls += 1;
      }

      currentOverEvents.add(e);

      // Process wickets (respecting ICC Free Hit, No-Ball, and Wide protections)
      final deliveryWasFreeHit = isFreeHitActive || e.isFreeHit;
      final isWicketAllowed = switch (e.wicketType) {
        WicketType.none => false,
        _ when deliveryWasFreeHit => e.wicketType.allowedOnFreeHit,
        _ when e.extraType == ExtraType.noBall => e.wicketType.allowedOnNoBall,
        _ when e.extraType == ExtraType.wide => e.wicketType.allowedOnWide,
        _ => true,
      };
      final effectiveWicket = isWicketAllowed ? e.wicketType : WicketType.none;

      // Update free-hit state for the NEXT delivery:
      // • Qualifying No-Ball -> turns Free Hit ON
      // • Wide or another No-Ball during Free Hit -> Free Hit CARRIES OVER
      // • Legal delivery (including Run Out / Bye / Leg-Bye on a Free Hit) -> ends Free Hit
      if (e.extraType == ExtraType.noBall) {
        final qualifies = switch (rules.freeHitRule) {
          FreeHitRule.allNoBalls => true,
          FreeHitRule.footNoBallsOnly => e.isNoBallFoot,
          FreeHitRule.none => false,
        };
        if (qualifies) {
          isFreeHitActive = true;
        }
      } else if (e.extraType == ExtraType.wide || e.extraType == ExtraType.penalty) {
        // Free hit strictly carries over across wides & penalties
      } else if (countsAsLegal) {
        isFreeHitActive = false;
      }

      // Odd runs rotate strike (before dismissal handling of incoming batter)
      if (swapRunsBasis.isOdd) {
        swapStrike();
      }

      if (effectiveWicket == WicketType.retiredHurt) {
        final outId = e.dismissedPlayerId ?? e.strikerId;
        final outBat = ensureBatter(outId);
        outBat.isRetiredHurt = true;
        outBat.dismissalText = 'retired hurt';
        if (!retiredHurtIds.contains(outId)) {
          retiredHurtIds.add(outId);
        }
        closePartnership();
        if (e.newBatterId != null) {
          ensureBatter(e.newBatterId!);
          if (strikerId == outId) {
            strikerId = e.newBatterId;
          } else {
            nonStrikerId = e.newBatterId;
          }
          pBat1 = strikerId ?? '';
          pBat2 = nonStrikerId ?? '';
          needsNewBatter = false;
        } else {
          if (strikerId == outId) {
            strikerId = null;
          } else {
            nonStrikerId = null;
          }
          needsNewBatter = true;
        }
      } else if (effectiveWicket.isDismissal) {
        final outId = e.dismissedPlayerId ?? e.strikerId;
        final outBat = ensureBatter(outId);
        outBat.isOut = true;
        outBat.isRetiredHurt = false;
        outBat.dismissalText = formatDismissal(e.copyWith(wicketType: effectiveWicket));
        dismissedIds.add(outId);
        wickets += 1;
        currentOverWickets += 1;

        if (effectiveWicket.creditsBowler) {
          bowler.wickets += 1;
        }

        fowList.add(FallOfWicket(
          wicketNumber: wickets,
          runsAtFall: totalRuns,
          legalBallsAtFall: legalBalls,
          dismissedPlayerId: outId,
          wicketType: effectiveWicket,
        ));

        closePartnership();

        final allOutNow = wickets >= rules.maxWicketsPerInnings;
        if (allOutNow) {
          needsNewBatter = false;
          if (strikerId == outId) strikerId = null;
          if (nonStrikerId == outId) nonStrikerId = null;
        } else if (rules.allowLastManBatting && wickets == rules.playersPerTeam - 1) {
          // Last-man standing: surviving batter bats alone on strike!
          if (strikerId == outId) {
            strikerId = nonStrikerId;
          }
          nonStrikerId = null;
          needsNewBatter = false;
          pBat1 = strikerId ?? '';
          pBat2 = '';
        } else if (e.newBatterId != null) {
          ensureBatter(e.newBatterId!);
          if (strikerId == outId) {
            strikerId = e.newBatterId;
          } else {
            nonStrikerId = e.newBatterId;
          }
          pBat1 = strikerId ?? '';
          pBat2 = nonStrikerId ?? '';
          needsNewBatter = false;
        } else {
          if (strikerId == outId) {
            strikerId = null;
          } else {
            nonStrikerId = null;
          }
          needsNewBatter = true;
        }
      }

      // Close over when legal deliveries reach ballsPerOver
      if (currentOverLegalBalls >= ballsPerOver) {
        final hasBowlerExtras = currentOverEvents.any(
          (ev) => ev.extraType == ExtraType.wide || ev.extraType == ExtraType.noBall,
        );
        if (currentOverBowlerRuns == 0 && !hasBowlerExtras) {
          bowler.maidens += 1;
        }
        overSummaries.add(OverSummary(
          overNumber: overSummaries.length,
          runs: currentOverRuns,
          wickets: currentOverWickets,
          cumulativeRuns: totalRuns,
          bowlerId: currentOverBowlerId,
          balls: List.unmodifiable(currentOverEvents),
        ));
        previousOverBowlerId = currentOverBowlerId;
        currentOverEvents = [];
        currentOverRuns = 0;
        currentOverBowlerRuns = 0;
        currentOverWickets = 0;
        currentOverLegalBalls = 0;
        // End of over swaps strike unless last-man-alone
        if (strikerId != null && nonStrikerId != null) {
          swapStrike();
        }
        needsNewBowler = true;
      }
    }

    // Add current in-progress partnership
    if (pBat1.isNotEmpty || pBat2.isNotEmpty) {
      if (pBalls > 0 || pRuns > 0 || !needsNewBatter) {
        partnerships.add(Partnership(
          batter1Id: pBat1,
          batter2Id: pBat2,
          runs: pRuns,
          balls: pBalls,
          batter1Runs: pBat1Runs,
          batter2Runs: pBat2Runs,
          extras: pExtras,
          isCurrent: true,
        ));
      }
    }

    final isAllOut = wickets >= rules.maxWicketsPerInnings;
    final oversComplete = effectiveMaxBalls > 0 && legalBalls >= effectiveMaxBalls;
    final targetAchieved = effectiveTarget != null && totalRuns >= effectiveTarget;
    final isInningsComplete = innings.isDeclared ||
        innings.status == InningsStatus.completed ||
        innings.status == InningsStatus.declared ||
        innings.status == InningsStatus.allOut ||
        isAllOut ||
        oversComplete ||
        targetAchieved;

    if (isInningsComplete) {
      needsNewBowler = false;
      needsNewBatter = false;
    }

    final crr = legalBalls == 0 ? 0.0 : totalRuns / (legalBalls / ballsPerOver);
    double? rrr;
    if (effectiveTarget != null && effectiveMaxBalls > 0) {
      final runsLeft = effectiveTarget - totalRuns;
      final ballsLeft = effectiveMaxBalls - legalBalls;
      if (runsLeft <= 0) {
        rrr = 0.0;
      } else if (ballsLeft > 0) {
        rrr = runsLeft / (ballsLeft / ballsPerOver);
      }
    }

    final projected = effectiveMaxBalls <= 0
        ? totalRuns
        : legalBalls == 0
            ? (rules.oversPerInnings * 8)
            : (crr * (effectiveMaxBalls / ballsPerOver)).round();

    final battingCard = batterOrder.map((id) {
      final b = batterMap[id]!;
      final atCrease = !b.isOut && !b.isRetiredHurt && (id == strikerId || id == nonStrikerId);
      return BatterLine(
        playerId: id,
        runs: b.runs,
        balls: b.balls,
        fours: b.fours,
        sixes: b.sixes,
        isOut: b.isOut,
        isRetiredHurt: b.isRetiredHurt,
        dismissalText: b.dismissalText,
        isOnStrike: id == strikerId && !isInningsComplete,
        isAtCrease: atCrease,
      );
    }).toList();

    final bowlingCard = bowlerOrder.map((id) {
      final bw = bowlerMap[id]!;
      return BowlerLine(
        playerId: id,
        legalBalls: bw.legalBalls,
        maidens: bw.maidens,
        runsConceded: bw.runsConceded,
        wickets: bw.wickets,
        wides: bw.wides,
        noBalls: bw.noBalls,
        dots: bw.dots,
      );
    }).toList();

    return InningsSnapshot(
      inningsId: innings.id,
      totalRuns: totalRuns,
      wickets: wickets,
      legalBalls: legalBalls,
      maxBalls: effectiveMaxBalls,
      ballsPerOver: ballsPerOver,
      strikerId: strikerId,
      nonStrikerId: nonStrikerId,
      currentBowlerId: currentBowlerId,
      previousOverBowlerId: previousOverBowlerId,
      needsNewBatter: needsNewBatter,
      needsNewBowler: needsNewBowler,
      isFreeHitActive: isFreeHitActive,
      isInningsComplete: isInningsComplete,
      isAllOut: isAllOut,
      targetAchieved: targetAchieved,
      targetRuns: effectiveTarget,
      currentRunRate: crr,
      requiredRunRate: rrr,
      projectedScore: projected,
      activePowerplay: rules.activePowerplay(legalBalls ~/ ballsPerOver),
      extras: ExtrasBreakdown(
        wides: widesTotal,
        noBalls: noBallsTotal,
        byes: byesTotal,
        legByes: legByesTotal,
        penalties: penaltiesTotal,
      ),
      battingCard: battingCard,
      bowlingCard: bowlingCard,
      fallOfWickets: fowList,
      partnerships: partnerships,
      overSummaries: overSummaries,
      activeEvents: activeEvents,
      currentOverEvents: currentOverEvents,
      wagonShots: wagonShots,
      pitchDots: pitchDots,
      retiredHurtIds: retiredHurtIds,
      dismissedIds: dismissedIds,
    );
  }

  /// Marks the most recent active event as superseded (One-Tap Undo).
  static List<BallEvent> undoLastEvent(List<BallEvent> events, String inningsId) {
    final active = events
        .where((e) => e.inningsId == inningsId && !e.isSuperseded)
        .toList()
      ..sort((a, b) => a.sequenceNo.compareTo(b.sequenceNo));
    if (active.isEmpty) return events;
    final lastUuid = active.last.eventUuid;
    return events
        .map((e) => e.eventUuid == lastUuid
            ? e.copyWith(isSuperseded: true, syncStatus: SyncStatus.pending)
            : e)
        .toList();
  }

  /// Replaces a past delivery immutably by superseding it and appending a
  /// replacement carrying the same [sequenceNo] and `supersedesEventUuid`.
  static List<BallEvent> replaceEvent({
    required List<BallEvent> events,
    required String targetEventUuid,
    required BallEvent replacement,
  }) {
    final updated = <BallEvent>[];
    for (final e in events) {
      if (e.eventUuid == targetEventUuid) {
        updated.add(e.copyWith(isSuperseded: true, syncStatus: SyncStatus.pending));
        updated.add(replacement.copyWith(
          sequenceNo: e.sequenceNo,
          supersedesEventUuid: e.eventUuid,
          isSuperseded: false,
          syncStatus: SyncStatus.pending,
        ));
      } else {
        updated.add(e);
      }
    }
    return updated;
  }
}
