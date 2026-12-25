-- StillDrop: identity + scores redesign (2026-12-25)
-- Replaces the unauthenticated leaderboard_scores table / RPCs.
-- Requires: Authentication -> Sign In / Providers -> "Allow anonymous sign-ins" enabled.

create extension if not exists citext with schema extensions;

-- ------------------------------------------------------------------
-- 1) Players: identity = Supabase auth user (anonymous sign-in)
-- ------------------------------------------------------------------
create table public.players (
  id         uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  nickname   extensions.citext not null unique
             constraint players_nickname_len check (char_length(nickname) between 3 and 18)
             constraint players_nickname_chars check (nickname::text ~ '^[A-Za-z0-9ÇĞİÖŞÜçğıöşü _.\-]+$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.players enable row level security;

create policy players_read on public.players
  for select to anon, authenticated using (true);
create policy players_insert_own on public.players
  for insert to authenticated with check ((select auth.uid()) = id);
create policy players_update_own on public.players
  for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- ------------------------------------------------------------------
-- 2) Scores: one row per finished game
-- ------------------------------------------------------------------
create table public.scores (
  id           bigint generated always as identity primary key,
  player_id    uuid not null default auth.uid() references public.players(id) on delete cascade,
  score        int not null check (score between 0 and 10000000),
  lines        int not null check (lines between 0 and 100000),
  level        int not null check (level between 1 and 99),
  duration_sec int not null check (duration_sec between 1 and 7200),
  day_seconds  int not null default 0 check (day_seconds between 0 and 86400),
  played_at    timestamptz not null default now(),
  play_day     date not null default (now() at time zone 'Europe/Istanbul')::date
);
create index scores_day_score_idx on public.scores (play_day, score desc);
create index scores_player_idx    on public.scores (player_id, played_at desc);
alter table public.scores enable row level security;

create policy scores_read on public.scores
  for select to anon, authenticated using (true);
create policy scores_insert_own on public.scores
  for insert to authenticated with check ((select auth.uid()) = player_id);
-- No update/delete policies: scores are immutable for clients.

-- ------------------------------------------------------------------
-- 3) Insert guard: server decides who/when, basic plausibility + rate limit
-- ------------------------------------------------------------------
create or replace function public.scores_guard()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  new.player_id := auth.uid();
  new.played_at := now();
  new.play_day  := (now() at time zone 'Europe/Istanbul')::date;
  if new.player_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if new.score > new.lines * 1200 * greatest(new.level, 1) + new.duration_sec * 60 + 5000 then
    raise exception 'implausible_score' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.scores s
    where s.player_id = new.player_id
      and s.played_at > now() - interval '5 seconds'
  ) then
    raise exception 'rate_limited' using errcode = '22023';
  end if;
  return new;
end
$$;

create trigger scores_guard
  before insert on public.scores
  for each row execute function public.scores_guard();

-- ------------------------------------------------------------------
-- 4) Leaderboard: best score per player in period, current nickname,
--    top N plus the caller's own row
-- ------------------------------------------------------------------
create or replace function public.get_leaderboard(p_period text, p_limit int default 10)
returns table (rank bigint, nickname text, best_score int, is_me boolean)
language sql
stable
security invoker
set search_path = ''
as $$
  with b as (
    select case p_period
      when 'weekly'  then date_trunc('week',  now() at time zone 'Europe/Istanbul')::date
      when 'monthly' then date_trunc('month', now() at time zone 'Europe/Istanbul')::date
      when 'yearly'  then date_trunc('year',  now() at time zone 'Europe/Istanbul')::date
      else (now() at time zone 'Europe/Istanbul')::date
    end as from_day
  ),
  best as (
    select s.player_id, max(s.score) as best_score
    from public.scores s, b
    where s.play_day >= b.from_day
    group by s.player_id
  ),
  ranked as (
    select rank() over (order by best.best_score desc) as rank,
           p.nickname::text as nickname,
           best.best_score,
           coalesce(best.player_id = (select auth.uid()), false) as is_me
    from best
    join public.players p on p.id = best.player_id
  )
  select r.rank, r.nickname, r.best_score, r.is_me
  from ranked r
  where r.rank <= least(greatest(p_limit, 1), 50) or r.is_me
  order by r.rank, r.nickname;
$$;

-- ------------------------------------------------------------------
-- 5) Nickname: create/update own profile with readable errors
-- ------------------------------------------------------------------
create or replace function public.set_nickname(p_nickname text)
returns json
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if auth.uid() is null then
    return json_build_object('ok', false, 'error', 'not_authenticated');
  end if;
  insert into public.players (id, nickname)
  values (auth.uid(), trim(p_nickname))
  on conflict (id) do update
    set nickname = excluded.nickname, updated_at = now();
  return json_build_object('ok', true, 'nickname', trim(p_nickname));
exception
  when unique_violation then
    return json_build_object('ok', false, 'error', 'taken');
  when check_violation then
    return json_build_object('ok', false, 'error', 'invalid');
end
$$;

-- ------------------------------------------------------------------
-- 6) Privileges: least privilege on top of RLS
-- ------------------------------------------------------------------
revoke all on public.players, public.scores from anon, authenticated;
grant select on public.players, public.scores to anon, authenticated;
grant insert, update (nickname, updated_at) on public.players to authenticated;
grant insert (score, lines, level, duration_sec, day_seconds) on public.scores to authenticated;

revoke all on function public.get_leaderboard(text, int) from public;
revoke all on function public.set_nickname(text) from public;
revoke all on function public.scores_guard() from public;
grant execute on function public.get_leaderboard(text, int) to anon, authenticated;
grant execute on function public.set_nickname(text) to authenticated;

-- ------------------------------------------------------------------
-- 7) Remove the old unauthenticated leaderboard (approved: drop old data)
-- ------------------------------------------------------------------
drop function if exists public.submit_stilldrop_score(text, text, integer, integer);
drop function if exists public.get_stilldrop_leaderboard(text);
drop table if exists public.leaderboard_scores;
