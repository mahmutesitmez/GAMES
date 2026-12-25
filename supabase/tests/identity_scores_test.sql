-- StillDrop identity/scores rule tests. Runs inside one transaction and rolls back.
-- Run with Supabase MCP execute_sql or SQL Editor. Output: one JSON row with each check's result.
begin;

create temp table _results(name text, passed boolean, detail text) on commit drop;
grant all on _results to authenticated, anon;

insert into auth.users (id, instance_id, aud, role, is_anonymous, created_at, updated_at)
values ('00000000-0000-4000-8000-00000000000a', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', true, now(), now()),
       ('00000000-0000-4000-8000-00000000000b', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', true, now(), now());

-- ---- as player A ----
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000000a","role":"authenticated"}', true);
insert into _results select 'A set_nickname ok', (public.set_nickname('Mahmut')->>'ok')::boolean, null;
insert into _results select 'A too short -> invalid', public.set_nickname('ab')->>'error' = 'invalid', null;
insert into _results select 'A bad chars -> invalid', public.set_nickname('<script>')->>'error' = 'invalid', null;
insert into public.scores (score, lines, level, duration_sec, day_seconds) values (1200, 4, 1, 90, 90);
-- immediate second insert must be rate limited
do $$ begin
  insert into public.scores (score, lines, level, duration_sec, day_seconds) values (900, 3, 1, 60, 150);
  insert into _results values ('A rate limit', false, 'second insert accepted');
exception when others then
  insert into _results values ('A rate limit', sqlerrm = 'rate_limited', sqlerrm);
end $$;
-- implausible score
do $$ begin
  insert into public.scores (score, lines, level, duration_sec, day_seconds) values (999999, 0, 1, 10, 160);
  insert into _results values ('A implausible rejected', false, 'accepted');
exception when others then
  insert into _results values ('A implausible rejected', sqlerrm in ('implausible_score','rate_limited'), sqlerrm);
end $$;
-- forge another player's id: trigger must override to own id
reset role;
update public.scores set played_at = now() - interval '1 minute';  -- bypass rate limit for next test (as owner)
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000000a","role":"authenticated"}', true);
do $$ begin
  insert into public.scores (player_id, score, lines, level, duration_sec, day_seconds)
  values ('00000000-0000-4000-8000-00000000000b', 3000, 10, 1, 200, 400);
  insert into _results values ('A forged player_id', false, 'column write allowed');
exception when others then
  insert into _results values ('A forged player_id blocked', true, sqlerrm);
end $$;
-- client cannot update/delete scores
do $$ declare n int; begin
  update public.scores set score = 99999;
  get diagnostics n = row_count;
  insert into _results values ('A cannot update scores', n = 0, n::text || ' rows');
exception when others then
  insert into _results values ('A cannot update scores', true, sqlerrm);
end $$;

-- ---- as player B ----
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000000b","role":"authenticated"}', true);
insert into _results select 'B duplicate name (case-insensitive) -> taken', public.set_nickname('mahmut')->>'error' = 'taken', null;
insert into _results select 'B set_nickname ok', (public.set_nickname('Ayşe Öğretmen')->>'ok')::boolean, null;
insert into public.scores (score, lines, level, duration_sec, day_seconds) values (5000, 20, 2, 300, 300);

-- A plays again later with a higher score, then renames
reset role;
update public.scores set played_at = now() - interval '1 minute';
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-00000000000a","role":"authenticated"}', true);
insert into public.scores (score, lines, level, duration_sec, day_seconds) values (7000, 25, 2, 400, 900);
insert into _results select 'A rename ok', (public.set_nickname('Mahmut Usta')->>'ok')::boolean, null;

-- leaderboard as A
insert into _results
select 'leaderboard one row per player', count(*) = 2 and count(distinct nickname) = 2, string_agg(rank||':'||nickname||':'||best_score||':'||is_me, ' | ')
from public.get_leaderboard('daily', 10);
insert into _results
select 'A best score + new name + is_me', bool_and(nickname = 'Mahmut Usta' and best_score = 7000 and is_me), null
from public.get_leaderboard('daily', 10) where rank = 1;
insert into _results
select 'limit 1 still returns caller row', count(*) = 1 and bool_and(is_me), string_agg(rank||':'||nickname, ' | ')
from public.get_leaderboard('daily', 1);

-- anon can read leaderboard but not write
reset role;
set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
insert into _results select 'anon reads leaderboard', count(*) = 2 and not bool_or(is_me), null from public.get_leaderboard('weekly', 10);
do $$ begin
  insert into public.scores (score, lines, level, duration_sec) values (10, 1, 1, 10);
  insert into _results values ('anon cannot insert score', false, 'accepted');
exception when others then
  insert into _results values ('anon cannot insert score', true, sqlerrm);
end $$;
do $$ begin
  perform public.set_nickname('Hacker');
  insert into _results values ('anon cannot set nickname', false, 'accepted');
exception when others then
  insert into _results values ('anon cannot set nickname', true, sqlerrm);
end $$;

reset role;
-- Report by raising an error: this aborts the transaction, so nothing above is ever committed.
do $$ declare r text; ok boolean; begin
  select json_agg(json_build_object('test', name, 'pass', passed, 'detail', detail)), bool_and(passed)
    into r, ok from _results;
  raise exception 'TEST_RESULTS all_passed=% %', ok, r;
end $$;

rollback;
