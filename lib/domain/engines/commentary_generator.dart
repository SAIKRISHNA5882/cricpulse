import '../models/ball_event.dart';

/// Generates crisp broadcast-style commentary for every recorded BallEvent.
class CommentaryGenerator {
  const CommentaryGenerator._();

  static String describe({
    required BallEvent event,
    required String bowlerName,
    required String strikerName,
    String? fielderName,
    String? dismissedName,
  }) {
    if (event.isManualStrikeSwap) return 'Strike swapped manually.';
    if (event.isRetireReturn) return '$strikerName returns to the crease.';

    final overLabel = '${event.overNumber}.${event.ballInOver}';
    final prefix = '$overLabel $bowlerName to $strikerName: ';
    final fh = event.isFreeHit ? '[FREE HIT] ' : '';

    if (event.extraType == ExtraType.penalty) {
      return 'PENALTY! ${event.extraRuns} penalty runs awarded.';
    }

    if (event.wicketType == WicketType.retiredHurt) {
      return '$prefix${dismissedName ?? strikerName} retires hurt.';
    }

    if (event.wicketType.isDismissal) {
      final victim = dismissedName ?? strikerName;
      final how = switch (event.wicketType) {
        WicketType.bowled => 'BOWLED! Timber! Shatters the stumps!',
        WicketType.caught => fielderName != null
            ? 'OUT! Caught by $fielderName — big breakthrough!'
            : 'OUT! Caught and bowled — sharp reflex!',
        WicketType.onePitchCatch =>
          'OUT! One-pitch catch taken cleanly by ${fielderName ?? 'the fielder'}!',
        WicketType.lbw => 'OUT! Plumb LBW in front of middle stump!',
        WicketType.runOut =>
          'RUN OUT! Brilliant direct hit from ${fielderName ?? 'the deep'}!',
        WicketType.stumped =>
          'STUMPED! Lightning glovework by ${fielderName ?? 'the keeper'}!',
        _ => 'OUT! ${event.wicketType.displayLabel}!',
      };
      return '$prefix$fh$how $victim departs.';
    }

    if (event.extraType == ExtraType.wide) {
      return event.extraRuns > 1
          ? '${prefix}WIDE! Plus extras — ${event.extraRuns} wides added.'
          : '${prefix}WIDE ball down the leg side.';
    }

    if (event.extraType == ExtraType.noBall) {
      final total = event.runsOffBat + event.extraRuns;
      return '$prefix$fh'
          'NO BALL! Overstepped — $total runs scored. Free hit coming up!';
    }

    if (event.extraType == ExtraType.bye) {
      return '$prefix${event.extraRuns} bye${event.extraRuns == 1 ? '' : 's'} taken.';
    }

    if (event.extraType == ExtraType.legBye) {
      return '$prefix${event.extraRuns} leg bye${event.extraRuns == 1 ? '' : 's'} off the pad.';
    }

    return switch (event.runsOffBat) {
      0 => '$prefix${fh}Dot ball, tight line and length.',
      1 => '$prefix${fh}Worked away into the gap for a single.',
      2 => '$prefix${fh}Good running between the wickets, 2 runs!',
      3 => '$prefix${fh}Deep into the outfield — they come back for 3!',
      4 => '$prefix${fh}FOUR! Cracked cleanly to the boundary rope!',
      6 => '$prefix${fh}SIX! Launched way back into the stands!',
      _ => '$prefix$fh${event.runsOffBat} runs scored.',
    };
  }
}
