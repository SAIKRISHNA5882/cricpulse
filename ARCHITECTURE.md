# CricPulse — Architecture & Technical Blueprint

CricPulse is a zero-cost-infrastructure, offline-first Cricket Scoring Mobile App (Android & iOS) and Live Public Web Scorecard, Tournament Portal & OBS Broadcast Overlay built from a **single unified Flutter monorepo** (`lib/`).

## 1. High-Level Architecture

```text
┌─────────────────────────────────────────────────────────────────────────┐
│                          Presentation Layer                             │
│  Mobile Scorer Console  │  Public Web Match Center  │  Tournament Hub   │
│  Quick Match / Wizard   │  OBS Broadcast Overlay    │  Analytics Charts │
│              (Riverpod StateNotifier / AsyncNotifier + go_router)       │
└───────────────────────────────┬─────────────────────────────────────────┘
                                │ watches / dispatches immutable commands
┌───────────────────────────────▼─────────────────────────────────────────┐
│                       Pure Domain Layer (Zero I/O)                      │
│  MatchRulesConfig (JSON)   │  BallEvent (Immutable Event-Sourced Log)   │
│  ScorecardProjector        │  NRRCalculator (ICC All-Out Rule)          │
│  FixtureGenerator          │  TournamentStatsCalculator (Caps & MVP)    │
│  CommentaryGenerator       │  MatchStateSnapshot                        │
└───────────────────────────────┬─────────────────────────────────────────┘
                                │ repository interfaces
┌───────────────────────────────▼─────────────────────────────────────────┐
│                    Data & Offline-First Sync Layer                      │
│  AppDatabase (Drift SQLite on Android/iOS, IndexedDB/WASM on Web)       │
│  Outbox Queue (sync_status: pending | synced | failed + event_uuid)     │
│  SyncEngine (Exponential backoff, idempotent batch push, auto-resume)   │
│  CricketRepository ──┬── MockLocalBackend (USE_MOCK_BACKEND=true)       │
│                      └── SupabaseCricketRepository (Postgres+Realtime)  │
└─────────────────────────────────────────────────────────────────────────┘
```

## 2. Folder Structure (Feature-First Clean Architecture)

```text
lib/
├── main.dart                     # Bootstrap, ProviderScope, env config
├── app.dart                      # MaterialApp.router, theme, responsive shell
├── core/
│   ├── config/app_config.dart    # USE_MOCK_BACKEND, SUPABASE_URL, ANON_KEY
│   ├── routing/app_router.dart   # Deep-linked go_router routes (Web & Mobile)
│   ├── theme/app_theme.dart      # High-contrast sports dark/light palette
│   └── utils/                    # Formatters, ID generators, share helpers
├── domain/
│   ├── models/                   # Immutable Equatable/JSON models
│   │   ├── match_rules_config.dart
│   │   ├── ball_event.dart
│   │   ├── team_player.dart
│   │   ├── match_models.dart
│   │   ├── tournament_models.dart
│   │   └── scorecard_models.dart
│   └── engines/                  # Pure deterministic calculators
│       ├── scorecard_projector.dart
│       ├── nrr_calculator.dart
│       ├── fixture_generator.dart
│       ├── tournament_calculator.dart
│       └── commentary_generator.dart
├── data/
│   ├── local/
│   │   ├── app_database.dart     # Drift tables + queries + outbox queue
│   │   └── connection/           # Conditional native/web SQLite openers
│   ├── remote/
│   │   ├── supabase_client_provider.dart
│   │   └── supabase_cricket_repository.dart
│   ├── repositories/
│   │   ├── cricket_repository.dart
│   │   ├── mock_local_backend.dart
│   │   └── offline_first_repository.dart
│   ├── seed/seed_data.dart       # Rich demo tournaments & live match data
│   └── sync/sync_engine.dart     # Outbox worker + connectivity monitor
└── presentation/
    ├── providers/                # Riverpod providers & controllers
    ├── widgets/                  # Charts (Manhattan, Worm, Wagon Wheel),
    │                             # Pitch Map, Responsive Shell, Sync Badge
    └── screens/
        ├── home_screen.dart
        ├── auth_screen.dart
        ├── quick_match_screen.dart
        ├── tournament_wizard_screen.dart
        ├── scorer_console_screen.dart
        ├── match_center_screen.dart
        ├── tournament_hub_screen.dart
        ├── player_stats_screen.dart
        └── obs_overlay_screen.dart
```

## 3. Event-Sourcing Design (Core IP)

Aggregate scores are **never** mutated in place. Every delivery, penalty, retirement, or undo creates or supersedes an immutable `BallEvent` keyed by `event_uuid`.

1. **Append**: Recording a ball appends a new `BallEvent` with the next monotonic `sequence_no`, writes it to local Drift SQLite inside a transaction, and enqueues an outbox record (`sync_status = pending`).
2. **Undo**: One-tap Undo marks the latest active `BallEvent` as `is_superseded = true` (preserving full audit trail) and re-runs `ScorecardProjector.project(...)`.
3. **Edit Past Ball**: Marks the target event superseded and inserts a replacement event carrying `supersedes_event_uuid`, maintaining the exact `sequence_no` order and deterministically recomputing every downstream batting, bowling, partnership, FOW, free-hit, strike-rotation, and chart value.
4. **Idempotent Sync**: `event_uuid` is the primary key in PostgreSQL (`ball_events.event_uuid`). Retrying a batch push after flaky stadium connectivity is 100% safe and never double-counts runs or wickets.

## 4. Zero-Cost Deployment Architecture

| Layer | Service | Free Tier Limit |
| :--- | :--- | :--- |
| Mobile App | Android (Play Store) / iOS (App Store) | One-time store fees only |
| Web Portal & Overlay | Firebase Hosting / Vercel / Cloudflare Pages | Free static SPA hosting + HTTPS |
| Database + Auth + Realtime | Supabase Free Tier | 500 MB Postgres, 50K MAU, Realtime |
| Offline Storage | Drift SQLite / IndexedDB | Unlimited on-device |
| CI/CD | GitHub Actions | 2,000 free min/month |

## 5. Deep-Linked Routes (`go_router`)

| Route | Purpose |
| :--- | :--- |
| `/` | Home dashboard (live/upcoming/completed matches, quick actions, sync status) |
| `/auth` | Email/Magic-Link Supabase Auth or instant Guest Scorer Mode |
| `/quick-match` | Preset-driven match creator (Box, Tape-Ball, T20, ODI, Test, Custom) |
| `/tournament/new` | Multi-stage tournament wizard (League, Knockout, Group+KO, Swiss) |
| `/score/:matchId` | Thumb-first live scorer console (offline-first) |
| `/match/:matchId` | Public Live Match Center (commentary, scorecard, charts, QR share) |
| `/tournament/:tournamentId` | Tournament Hub (points table, NRR, brackets, Orange/Purple/MVP) |
| `/player/:playerId` | Player career stats & wagon-wheel profile |
| `/overlay/:matchId` | Transparent / chroma-key OBS & YouTube Live lower-third ticker |

## 6. Domain Rule Engine Highlights

- **ICC Free Hit**: On all no-balls (or foot no-balls only, per `MatchRulesConfig`), the next legal delivery is flagged `is_free_hit = true` (preserved across subsequent wides/no-balls). Batters can only be dismissed `runOut`, `hitBallTwice`, or `obstructingField` on a free hit.
- **Wide / No-Ball + Extra Runs**: Wides count as `extra_runs` (1 penalty + any runs run/byes) and do not consume a legal delivery. No-balls add 1 penalty + `runs_off_bat` (or byes/leg-byes on a no-ball) and increment balls faced for the batter (unless configured otherwise) without consuming a legal delivery in the over.
- **NRR All-Out Rule (ICC)**: When a team is bowled out inside its allotted overs, `overs_faced` for NRR calculation is set to the **full quota of overs** (`max_balls / 6.0`). Revised DLS/VJD targets override par overs cleanly.
- **Box/Turf & Tape-Ball Presets**: Support wall runs, 1-pitch 1-hand catches, last-man-standing batting, custom overs/ball-per-over, super overs, and bowl-outs.
