-- =============================================================================
-- CricPulse — Supabase PostgreSQL Schema (Zero-Cost Free Tier Ready)
-- Includes: Tables, Indexes, RLS Policies, Realtime Publication, & RPCs
-- Run in Supabase SQL Editor after creating your free project.
-- =============================================================================

create extension if not exists "pgcrypto";

-- -----------------------------------------------------------------------------
-- 1. PROFILES (extends auth.users)
-- -----------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'Scorer',
  role text not null default 'scorer' check (role in ('admin', 'organizer', 'scorer', 'viewer')),
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "Profiles are publicly viewable"
  on public.profiles for select using (true);

create policy "Users can update own profile"
  on public.profiles for update using (auth.uid() = id);

create policy "Users can insert own profile"
  on public.profiles for insert with check (auth.uid() = id);

-- -----------------------------------------------------------------------------
-- 2. TEAMS & PLAYERS
-- -----------------------------------------------------------------------------
create table if not exists public.teams (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  short_name text not null check (char_length(short_name) <= 6),
  city text not null default '',
  primary_color text not null default '#0EA5E9',
  secondary_color text not null default '#0F172A',
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.players (
  id uuid primary key default gen_random_uuid(),
  team_id uuid references public.teams(id) on delete set null,
  full_name text not null,
  short_name text not null default '',
  jersey_number int not null default 0,
  role text not null default 'allRounder'
    check (role in ('batter', 'bowler', 'allRounder', 'wicketKeeper')),
  batting_style text not null default 'rightHand'
    check (batting_style in ('rightHand', 'leftHand')),
  bowling_style text not null default 'Right-arm Medium',
  is_captain boolean not null default false,
  is_wicketkeeper boolean not null default false,
  avatar_color text not null default '#10B981',
  avatar_url text,
  created_at timestamptz not null default now()
);

create index if not exists idx_players_team_id on public.players(team_id);

-- -----------------------------------------------------------------------------
-- 3. TOURNAMENTS
-- -----------------------------------------------------------------------------
create table if not exists public.tournaments (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  season text not null default '2026',
  venue text not null default '',
  format text not null default 'league'
    check (format in ('league', 'knockout', 'groupKnockout', 'swiss')),
  preset_type text not null default 't20'
    check (preset_type in ('boxTurf', 'tapeBall', 't20', 'odi', 'multiDayTest', 'custom')),
  rules_config jsonb not null default '{}'::jsonb,
  start_date timestamptz not null default now(),
  end_date timestamptz,
  status text not null default 'upcoming'
    check (status in ('upcoming', 'live', 'completed')),
  organizer_id uuid references auth.users(id) on delete set null,
  share_code text not null unique default substring(md5(random()::text), 1, 8),
  points_win int not null default 2,
  points_tie int not null default 1,
  points_no_result int not null default 1,
  points_loss int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.tournament_teams (
  tournament_id uuid not null references public.tournaments(id) on delete cascade,
  team_id uuid not null references public.teams(id) on delete cascade,
  group_name text not null default 'A',
  seed int not null default 1,
  primary key (tournament_id, team_id)
);

-- -----------------------------------------------------------------------------
-- 4. MATCHES, SQUADS, & INNINGS
-- -----------------------------------------------------------------------------
create table if not exists public.matches (
  id uuid primary key default gen_random_uuid(),
  tournament_id uuid references public.tournaments(id) on delete set null,
  title text not null,
  stage text not null default 'League'
    check (stage in ('League', 'Group', 'Quarter-Final', 'Semi-Final', 'Final', 'Super Over', 'Friendly', 'Swiss')),
  group_name text,
  round_number int not null default 1,
  match_number int not null default 1,
  team_a_id uuid not null references public.teams(id),
  team_b_id uuid not null references public.teams(id),
  toss_winner_id uuid references public.teams(id),
  toss_decision text check (toss_decision in ('bat', 'bowl')),
  rules_config jsonb not null default '{}'::jsonb,
  status text not null default 'scheduled'
    check (status in ('scheduled', 'live', 'inningsBreak', 'completed', 'abandoned', 'tied')),
  scheduled_at timestamptz not null default now(),
  venue text not null default '',
  target_runs int,
  revised_target_runs int,
  revised_overs_balls int,
  dls_notes text,
  winner_team_id uuid references public.teams(id),
  result_summary text not null default '',
  is_super_over boolean not null default false,
  parent_match_id uuid references public.matches(id) on delete set null,
  locked_at timestamptz,
  captain_a_signature text,
  captain_b_signature text,
  umpire_signature text,
  scorer_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_matches_tournament_id on public.matches(tournament_id);
create index if not exists idx_matches_status on public.matches(status);

create table if not exists public.match_squads (
  match_id uuid not null references public.matches(id) on delete cascade,
  team_id uuid not null references public.teams(id) on delete cascade,
  player_id uuid not null references public.players(id) on delete cascade,
  batting_order int not null default 1,
  is_playing boolean not null default true,
  primary key (match_id, team_id, player_id)
);

create table if not exists public.innings (
  id uuid primary key default gen_random_uuid(),
  match_id uuid not null references public.matches(id) on delete cascade,
  innings_number int not null,
  batting_team_id uuid not null references public.teams(id),
  bowling_team_id uuid not null references public.teams(id),
  status text not null default 'inProgress'
    check (status in ('inProgress', 'completed', 'declared', 'allOut')),
  is_super_over boolean not null default false,
  is_declared boolean not null default false,
  is_follow_on boolean not null default false,
  max_balls int not null default 120,
  target_runs int,
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  unique (match_id, innings_number)
);

create index if not exists idx_innings_match_id on public.innings(match_id);

-- -----------------------------------------------------------------------------
-- 5. IMMUTABLE EVENT-SOURCED BALL LOG (Core IP)
-- -----------------------------------------------------------------------------
create table if not exists public.ball_events (
  event_uuid uuid primary key,
  innings_id uuid not null references public.innings(id) on delete cascade,
  match_id uuid not null references public.matches(id) on delete cascade,
  sequence_no bigint not null,
  over_number int not null default 0,
  ball_in_over int not null default 0,
  is_legal_delivery boolean not null default true,
  striker_id uuid not null references public.players(id),
  non_striker_id uuid not null references public.players(id),
  bowler_id uuid not null references public.players(id),
  runs_off_bat int not null default 0 check (runs_off_bat >= 0),
  extra_type text not null default 'none'
    check (extra_type in ('none', 'wide', 'noBall', 'bye', 'legBye', 'penalty')),
  extra_runs int not null default 0 check (extra_runs >= 0),
  penalty_to_batting boolean not null default true,
  wicket_type text not null default 'none'
    check (wicket_type in (
      'none', 'bowled', 'caught', 'lbw', 'runOut', 'stumped',
      'hitWicket', 'hitBallTwice', 'obstructingField', 'timedOut',
      'retiredOut', 'retiredHurt', 'onePitchCatch'
    )),
  dismissed_player_id uuid references public.players(id),
  fielder_id uuid references public.players(id),
  new_batter_id uuid references public.players(id),
  wagon_wheel_x double precision check (wagon_wheel_x between 0 and 1),
  wagon_wheel_y double precision check (wagon_wheel_y between 0 and 1),
  pitch_map_x double precision check (pitch_map_x between 0 and 1),
  pitch_map_y double precision check (pitch_map_y between 0 and 1),
  is_free_hit boolean not null default false,
  is_no_ball_foot boolean not null default false,
  is_superseded boolean not null default false,
  supersedes_event_uuid uuid references public.ball_events(event_uuid),
  is_manual_strike_swap boolean not null default false,
  commentary text not null default '',
  client_created_at timestamptz not null default now(),
  server_received_at timestamptz not null default now()
);

create index if not exists idx_ball_events_match_seq
  on public.ball_events(match_id, innings_id, sequence_no);
create index if not exists idx_ball_events_active
  on public.ball_events(innings_id, sequence_no)
  where is_superseded = false;

-- -----------------------------------------------------------------------------
-- 6. ROW LEVEL SECURITY (Public Live Read + Authenticated Scorer Write)
-- -----------------------------------------------------------------------------
alter table public.teams enable row level security;
alter table public.players enable row level security;
alter table public.tournaments enable row level security;
alter table public.tournament_teams enable row level security;
alter table public.matches enable row level security;
alter table public.match_squads enable row level security;
alter table public.innings enable row level security;
alter table public.ball_events enable row level security;

-- Public read access for Live Web Scorecard & OBS Broadcast Overlay
create policy "Public read teams" on public.teams for select using (true);
create policy "Public read players" on public.players for select using (true);
create policy "Public read tournaments" on public.tournaments for select using (true);
create policy "Public read tournament_teams" on public.tournament_teams for select using (true);
create policy "Public read matches" on public.matches for select using (true);
create policy "Public read match_squads" on public.match_squads for select using (true);
create policy "Public read innings" on public.innings for select using (true);
create policy "Public read ball_events" on public.ball_events for select using (true);

-- Authenticated create/update policies
create policy "Auth manage teams" on public.teams
  for all using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');

create policy "Auth manage players" on public.players
  for all using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');

create policy "Organizer manage tournaments" on public.tournaments
  for all using (auth.uid() = organizer_id or organizer_id is null)
  with check (auth.role() = 'authenticated');

create policy "Auth manage tournament_teams" on public.tournament_teams
  for all using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');

create policy "Scorer manage unlocked matches" on public.matches
  for insert with check (auth.role() = 'authenticated');

create policy "Scorer update unlocked matches" on public.matches
  for update using (
    (auth.uid() = scorer_id or scorer_id is null) and locked_at is null
  );

create policy "Auth manage match_squads" on public.match_squads
  for all using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');

create policy "Scorer manage innings" on public.innings
  for all using (
    exists (
      select 1 from public.matches m
      where m.id = innings.match_id
        and (m.scorer_id = auth.uid() or m.scorer_id is null)
        and m.locked_at is null
    )
  )
  with check (auth.role() = 'authenticated');

create policy "Scorer insert/update unlocked ball_events" on public.ball_events
  for all using (
    exists (
      select 1 from public.matches m
      where m.id = ball_events.match_id
        and (m.scorer_id = auth.uid() or m.scorer_id is null)
        and m.locked_at is null
    )
  )
  with check (auth.role() = 'authenticated');

-- -----------------------------------------------------------------------------
-- 7. RPC FUNCTIONS (Idempotent Sync & Sign-Off Lock)
-- -----------------------------------------------------------------------------
create or replace function public.sync_ball_events_batch(p_events jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_event jsonb;
  v_synced uuid[] := '{}';
  v_rejected uuid[] := '{}';
  v_match_locked timestamptz;
  v_match_id uuid;
  v_event_uuid uuid;
begin
  for v_event in select * from jsonb_array_elements(p_events)
  loop
    v_event_uuid := (v_event->>'event_uuid')::uuid;
    v_match_id := (v_event->>'match_id')::uuid;

    select locked_at into v_match_locked from public.matches where id = v_match_id;
    if v_match_locked is not null then
      v_rejected := array_append(v_rejected, v_event_uuid);
      continue;
    end if;

    insert into public.ball_events (
      event_uuid, innings_id, match_id, sequence_no, over_number, ball_in_over,
      is_legal_delivery, striker_id, non_striker_id, bowler_id, runs_off_bat,
      extra_type, extra_runs, penalty_to_batting, wicket_type,
      dismissed_player_id, fielder_id, new_batter_id,
      wagon_wheel_x, wagon_wheel_y, pitch_map_x, pitch_map_y,
      is_free_hit, is_no_ball_foot, is_superseded, supersedes_event_uuid,
      is_manual_strike_swap, commentary, client_created_at
    ) values (
      v_event_uuid,
      (v_event->>'innings_id')::uuid,
      v_match_id,
      (v_event->>'sequence_no')::bigint,
      coalesce((v_event->>'over_number')::int, 0),
      coalesce((v_event->>'ball_in_over')::int, 0),
      coalesce((v_event->>'is_legal_delivery')::boolean, true),
      (v_event->>'striker_id')::uuid,
      (v_event->>'non_striker_id')::uuid,
      (v_event->>'bowler_id')::uuid,
      coalesce((v_event->>'runs_off_bat')::int, 0),
      coalesce(v_event->>'extra_type', 'none'),
      coalesce((v_event->>'extra_runs')::int, 0),
      coalesce((v_event->>'penalty_to_batting')::boolean, true),
      coalesce(v_event->>'wicket_type', 'none'),
      nullif(v_event->>'dismissed_player_id', '')::uuid,
      nullif(v_event->>'fielder_id', '')::uuid,
      nullif(v_event->>'new_batter_id', '')::uuid,
      nullif(v_event->>'wagon_wheel_x', '')::double precision,
      nullif(v_event->>'wagon_wheel_y', '')::double precision,
      nullif(v_event->>'pitch_map_x', '')::double precision,
      nullif(v_event->>'pitch_map_y', '')::double precision,
      coalesce((v_event->>'is_free_hit')::boolean, false),
      coalesce((v_event->>'is_no_ball_foot')::boolean, false),
      coalesce((v_event->>'is_superseded')::boolean, false),
      nullif(v_event->>'supersedes_event_uuid', '')::uuid,
      coalesce((v_event->>'is_manual_strike_swap')::boolean, false),
      coalesce(v_event->>'commentary', ''),
      coalesce((v_event->>'client_created_at')::timestamptz, now())
    )
    on conflict (event_uuid) do update set
      is_superseded = excluded.is_superseded,
      runs_off_bat = excluded.runs_off_bat,
      extra_type = excluded.extra_type,
      extra_runs = excluded.extra_runs,
      wicket_type = excluded.wicket_type,
      commentary = excluded.commentary,
      server_received_at = now();

    v_synced := array_append(v_synced, v_event_uuid);
  end loop;

  return jsonb_build_object(
    'synced', to_jsonb(v_synced),
    'rejected', to_jsonb(v_rejected)
  );
end;
$$;

create or replace function public.lock_match_signoff(
  p_match_id uuid,
  p_captain_a text,
  p_captain_b text,
  p_umpire text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.matches
  set
    captain_a_signature = p_captain_a,
    captain_b_signature = p_captain_b,
    umpire_signature = p_umpire,
    locked_at = now(),
    status = 'completed',
    updated_at = now()
  where id = p_match_id
    and locked_at is null;
end;
$$;

create or replace function public.get_tournament_leaderboard(p_tournament_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  with active_balls as (
    select be.*
    from public.ball_events be
    join public.matches m on m.id = be.match_id
    where m.tournament_id = p_tournament_id
      and be.is_superseded = false
      and be.is_manual_strike_swap = false
  ),
  batting as (
    select
      ab.striker_id as player_id,
      sum(ab.runs_off_bat)::int as runs,
      count(*) filter (where ab.extra_type not in ('wide', 'penalty'))::int as balls,
      count(*) filter (where ab.runs_off_bat = 4)::int as fours,
      count(*) filter (where ab.runs_off_bat = 6)::int as sixes
    from active_balls ab
    group by ab.striker_id
  ),
  bowling as (
    select
      ab.bowler_id as player_id,
      count(*) filter (where ab.is_legal_delivery)::int as legal_balls,
      sum(
        case
          when ab.extra_type in ('bye', 'legBye', 'penalty') then 0
          else ab.runs_off_bat + ab.extra_runs
        end
      )::int as runs_conceded,
      count(*) filter (
        where ab.wicket_type in ('bowled', 'caught', 'lbw', 'stumped', 'hitWicket', 'onePitchCatch')
      )::int as wickets
    from active_balls ab
    group by ab.bowler_id
  )
  select jsonb_build_object(
    'orange_cap', coalesce((
      select jsonb_agg(row_to_json(b) order by b.runs desc, b.balls asc)
      from (select * from batting limit 20) b
    ), '[]'::jsonb),
    'purple_cap', coalesce((
      select jsonb_agg(row_to_json(bw) order by bw.wickets desc, bw.runs_conceded asc)
      from (select * from bowling limit 20) bw
    ), '[]'::jsonb)
  );
$$;

-- -----------------------------------------------------------------------------
-- 8. REALTIME PUBLICATION
-- -----------------------------------------------------------------------------
alter publication supabase_realtime add table public.matches;
alter publication supabase_realtime add table public.innings;
alter publication supabase_realtime add table public.ball_events;
