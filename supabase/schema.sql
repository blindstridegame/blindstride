-- Blindstride leaderboard (v0.6). Paste this whole file into the Supabase SQL editor and run it.
-- It is safe to run again: it replaces functions and policies, and keeps players and scores.
-- It doesn't change tables that already exist. For those, run the files in migrations/.
--
-- The publishable key in index.html lets anyone read the board. It doesn't let them write to the
-- tables: scores and names only go in through post_score and set_display_name, which apply the
-- rules below. Player IDs are public, so both functions also ask for a secret that each device
-- makes up and never shows. Only its hash is stored, in a schema the API can't reach.
--
-- Scores are reported by the phone, so a determined cheat can still invent one. The rules only
-- keep out implausible ones. To review the best scores by hand:
--   select * from public.scores where flagged order by created_at desc;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table if not exists public.players (
  player_id uuid primary key,
  display_name text not null check (char_length(display_name) between 2 and 20),
  created_at timestamptz not null default now(),
  last_seen timestamptz not null default now()
);

create table if not exists private.player_secrets (
  player_id uuid primary key references public.players on delete cascade,
  secret_hash text not null
);

create table if not exists public.scores (
  id bigint generated always as identity primary key,
  player_id uuid not null references public.players on delete cascade,
  display_name text not null,
  date date not null,                   -- the player's own calendar day
  mode text not null,
  points int not null check (points between 0 and 1000),
  distance_error numeric,               -- inches in Tabletop, meters in Walk, null in Rotate
  angle_error numeric not null,         -- degrees
  created_at timestamptz not null default now(),
  flagged boolean not null generated always as (points > 950) stored,  -- worth a look; not rejected
  unique (player_id, date, mode),       -- a second post is a 409
  constraint scores_mode_check check (mode in ('tabletop', 'walk', 'rotate')),
  constraint scores_distance_error_check check (
    case when mode = 'rotate' then distance_error is null
    else distance_error is not null and abs(distance_error) <= 30 end),
  constraint scores_angle_error_check check (abs(angle_error) <= case when mode = 'rotate' then 720 else 200 end)
);
create index if not exists scores_board on public.scores (date, mode, points desc);

-- Anyone may read, except for the review flag. Nobody may write directly.
alter table public.players enable row level security;
alter table public.scores enable row level security;
alter table private.player_secrets enable row level security;
revoke all on public.players, public.scores, private.player_secrets from public, anon, authenticated;
grant select on public.players to anon, authenticated;
grant select (id, player_id, display_name, date, mode, points, distance_error, angle_error, created_at)
  on public.scores to anon, authenticated;
drop policy if exists "Anyone can read players" on public.players;
create policy "Anyone can read players" on public.players for select to anon, authenticated using (true);
drop policy if exists "Anyone can read scores" on public.scores;
create policy "Anyone can read scores" on public.scores for select to anon, authenticated using (true);

-- A basic filter. Spelling tricks such as "sh1t" or "f.u.c.k" are undone first. Words that also
-- turn up inside ordinary names (Yoshito, Dickinson, Scunthorpe) only count at a word's edge.
create or replace function private.name_allowed(name text) returns boolean
language sql immutable set search_path = '' as $$
  with plain as (select translate(lower(name), '013457@$!|', 'oieastasii') as t)
  select regexp_replace(t, '[^a-z]', '', 'g') !~
      'fuck|nigger|nigga|faggot|bitch|whore|pussy|penis|vagina|asshole|hitler|retard|rapist|porn|motherf'
    and regexp_replace(t, '[^a-z]+', ' ', 'g') !~
      '\m(shit|cunt|slut)|(shit|cunt|slut)\M|\m(ass|dick|cock|cocks|cum|fag|fags|rape|spic|kike|kikes|chink|coon|tits|twat|wank|wanker|nazi|nazis|paki|tranny|dyke|kkk)\M'
  from plain
$$;

-- Creates the player on their first post, checks the secret, and saves the name.
create or replace function private.save_player(p_player_id uuid, p_secret text, p_name text) returns text
language plpgsql set search_path = '' as $$
declare
  clean text := btrim(regexp_replace(p_name, '\s+', ' ', 'g'));
  hash text := encode(sha256(convert_to(p_secret, 'UTF8')), 'hex');
begin
  if p_player_id is null or char_length(coalesce(p_secret, '')) < 32 then
    raise exception 'bad_player' using errcode = '22023';
  end if;
  -- Also refuses control characters and invisible ones, which could hide or reverse text.
  if clean is null or char_length(clean) not between 2 and 20
    or clean ~ '[\u0001-\u001F\u007F-\u009F\u00AD\u200B-\u200F\u2028-\u202E\u2060-\u206F\u3164\uFEFF]'
    or not private.name_allowed(clean) then
    raise exception 'bad_name' using errcode = '22023';
  end if;

  insert into public.players (player_id, display_name) values (p_player_id, clean) on conflict do nothing;
  if found then
    insert into private.player_secrets values (p_player_id, hash);
  elsif not exists (select from private.player_secrets s where s.player_id = p_player_id and s.secret_hash = hash) then
    raise exception 'wrong_secret' using errcode = '42501';
  end if;
  update public.players set display_name = clean, last_seen = now() where player_id = p_player_id;
  update public.scores set display_name = clean where player_id = p_player_id and display_name <> clean;
  return clean;
end $$;

create or replace function public.set_display_name(p_player_id uuid, p_secret text, p_name text) returns text
language sql security definer set search_path = '' as $$
  select private.save_player(p_player_id, p_secret, p_name)
$$;

create or replace function public.post_score(
  p_player_id uuid, p_secret text, p_name text, p_date date, p_mode text,
  p_points int, p_distance_error numeric, p_angle_error numeric
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  clean text := private.save_player(p_player_id, p_secret, p_name);
begin
  -- The server's day is UTC. Every time zone is within a day of it.
  if p_date is null or p_date not between current_date - 1 and current_date + 1 then
    raise exception 'bad_date' using errcode = '22023';
  end if;
  insert into public.scores (player_id, display_name, date, mode, points, distance_error, angle_error)
    values (p_player_id, clean, p_date, p_mode, p_points, p_distance_error, p_angle_error);
end $$;

-- Both boards return { total, beaten, rows: the top 50, you: your row or null }.
-- Equal points share a rank. `beaten` is how many players have fewer points than you.
create or replace function public.board_today(p_date date, p_mode text, p_player_id uuid default null) returns jsonb
language sql stable set search_path = '' as $$
  with ranked as (
    select s.player_id, s.points, row_number() over (order by s.points desc, s.created_at, s.id) as place,
      jsonb_build_object('rank', rank() over (order by s.points desc), 'name', s.display_name, 'points', s.points,
        'distance_error', s.distance_error, 'angle_error', s.angle_error,
        'you', s.player_id is not distinct from p_player_id) as line
    from public.scores s where s.date = p_date and s.mode = p_mode
  ), you as (select * from ranked where player_id = p_player_id)
  select jsonb_build_object(
    'total', (select count(*) from ranked),
    'beaten', (select count(*) from ranked, you where ranked.points < you.points),
    'rows', (select coalesce(jsonb_agg(line order by place), '[]') from ranked where place <= 50),
    'you', (select line from you))
$$;

create or replace function public.board_all_time(p_mode text, p_player_id uuid default null) returns jsonb
language sql stable set search_path = '' as $$
  with totals as (
    select s.player_id, max(s.display_name) as name, sum(s.points) as points, count(*) as days,
      max(s.points) as best, min(s.id) as first
    from public.scores s where s.mode = p_mode group by s.player_id
  ), ranked as (
    select player_id, points, row_number() over (order by points desc, first) as place,
      jsonb_build_object('rank', rank() over (order by points desc), 'name', name, 'points', points,
        'days', days, 'best', best, 'you', player_id is not distinct from p_player_id) as line
    from totals
  ), you as (select * from ranked where player_id = p_player_id)
  select jsonb_build_object(
    'total', (select count(*) from ranked),
    'beaten', (select count(*) from ranked, you where ranked.points < you.points),
    'rows', (select coalesce(jsonb_agg(line order by place), '[]') from ranked where place <= 50),
    'you', (select line from you))
$$;

-- New functions are open to everyone by default, so close them and open only the four the game uses.
revoke execute on all functions in schema public, private from public, anon, authenticated;
grant execute on function
  public.set_display_name(uuid, text, text),
  public.post_score(uuid, text, text, date, text, int, numeric, numeric),
  public.board_today(date, text, uuid),
  public.board_all_time(text, uuid)
  to anon, authenticated;
