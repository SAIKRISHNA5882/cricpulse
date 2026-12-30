import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../widgets/app_shell.dart';

/// Simple, umpire-friendly reference for ICC No-Ball (Law 21), Wide (Law 22),
/// and Free Hit rules — matching the exact rules enforced by CricPulse's engine.
class RulesGuideScreen extends StatelessWidget {
  const RulesGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'No-Ball, Wide & Free Hit Rules',
      showBack: true,
      maxWidth: 780,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _RuleCard(
            badge: 'NO-BALL (NB)',
            accent: CricColors.blazeOrange,
            title: 'What happens when a No-Ball is bowled?',
            bullets: [
              '+1 penalty run is added to the team (plus any runs scored by the bat).',
              'The ball does NOT count as a legal ball — the bowler must bowl it again.',
              'The batsman CANNOT be given Bowled, Caught, LBW, Stumped, or Hit Wicket.',
              'ONLY Run Out, Hit Ball Twice, or Obstructing the Field are OUT.',
              'The NEXT delivery is automatically a FREE HIT! (In T20/ODI/Tape-Ball, all No-Balls give a Free Hit.)',
            ],
          ),
          SizedBox(height: 12),
          _RuleCard(
            badge: 'FREE HIT',
            accent: CricColors.royalBlue,
            title: 'What happens on a Free Hit ball?',
            bullets: [
              'Bowled, Caught, LBW, Stumped, and Hit Wicket are ALL NOT OUT!',
              'Run Out IS OUT! (Credit goes to the fielder, NOT the bowler.)',
              'If the Free Hit ball is a LEGAL ball (even if it is a dot, 1, 4, 6, Bye, Leg-Bye, or Run Out), the Free Hit ENDS.',
              'The next ball after a legal Free Hit goes back to normal.',
            ],
          ),
          SizedBox(height: 12),
          _RuleCard(
            badge: 'FREE HIT + WIDE / NO-BALL',
            accent: CricColors.wicketRed,
            title: 'What if the Free Hit ball is a WIDE or ANOTHER NO-BALL?',
            bullets: [
              'Free Hit + WIDE → +1 wide run, ball does NOT count, and the Free Hit CARRIES OVER to the next ball!',
              'Free Hit + NO-BALL → +1 no-ball run (+ any bat runs), ball does NOT count, and the Free Hit CARRIES OVER again!',
              'Free Hit + Wide + Stumped → NOT OUT! Free Hit protects against stumping and STAYS ON.',
              'Free Hit + Wide/No-Ball + Run Out → OUT! The batsman is out AND the Free Hit STILL carries over for the next legal ball.',
            ],
          ),
          SizedBox(height: 12),
          _RuleCard(
            badge: 'WIDE (WD)',
            accent: CricColors.royalBlue,
            title: 'What happens on a normal Wide ball (not a Free Hit)?',
            bullets: [
              '+1 extra run is added (plus any extra runs the batters take).',
              'The ball does NOT count as a legal ball — it must be re-bowled.',
              'Batsman CAN be given Stumped, Run Out, Hit Wicket, or Obstructing the Field.',
              'Batsman CANNOT be given Bowled, Caught, or LBW off a Wide.',
              'A normal Wide does NOT trigger a Free Hit.',
            ],
          ),
          SizedBox(height: 12),
          _RuleCard(
            badge: 'END OF OVER',
            accent: CricColors.subtlePositive,
            title: 'What if Ball 6 of an over is a No-Ball or Wide?',
            bullets: [
              'The over does NOT end because it was not a legal ball.',
              'If Ball 6 is a No-Ball, the bowler must re-bowl Ball 6 as a FREE HIT.',
              'Even if that re-bowled ball is a Wide, the over still waits and Free Hit stays ON until a legal ball is bowled!',
            ],
          ),
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.badge,
    required this.accent,
    required this.title,
    required this.bullets,
  });

  final String badge;
  final Color accent;
  final String title;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: accent.withValues(alpha: 0.55)),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w900,
                color: CricColors.primaryInk,
              ),
            ),
            const SizedBox(height: 8),
            ...bullets.map(
              (b) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        b,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.38,
                          color: CricColors.secondaryInk,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
