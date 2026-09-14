-- 0055 — delete the test squads and managers from the live tables.
--        Organiser instruction, 14 September 2026.
--
-- COFTA 2026 was played on 12–13 September and its results were kept on
-- another system (tourneyhub.co.uk), so nothing in `players` or
-- `teams.manager` was ever real. Checked before writing this:
--
--   players        214 rows — the dry-run squads plus earlier rehearsal lists
--   teams.manager  7 invented names (Magdy Rizk, Hany Farag, …)
--   match_events   1 row — a goal by a test player on 4 September, in a
--                  Group A match left in the first half since
--
-- DELETED, NOT DEACTIVATED. The documented way to clear a squad has been
-- `active = false`, which keeps the rows for a future reactivation. Here there
-- is nothing to reactivate: every name is invented, and a table of fake players
-- sitting behind a public read path is the wrong thing to keep.
--
-- THE ONE EVENT HAS TO GO FIRST, and the match it sits in goes back to
-- scheduled with it. `match_events.player_id` and `assist_player` both
-- reference `players`, so the delete cannot happen while that goal exists, and
-- a match stuck "in the first half" on a finished tournament is the same test
-- data. The reset mirrors what `reset_tournament()` does to a match; nothing
-- else about the fixtures, clubs, schedule or push subscriptions is touched.
--
-- `trophy_awards` also references `players` and was checked: it is empty.

begin;

delete from public.match_events where true;

update public.matches set
  status = 'scheduled', home_score = 0, away_score = 0,
  pens_home = 0, pens_away = 0, pens_decided = false,
  forfeit_side = null, clock_running = false, clock_anchor = null,
  clock_accum_ms = 0, locked = false, version = 0,
  controlled_by = null, controlled_at = null, updated_at = now()
where status <> 'scheduled' or home_score <> 0 or away_score <> 0;

delete from public.trophy_awards where true;
delete from public.players where true;
update public.teams set manager = null where manager is not null;

do $do$
declare n int;
begin
  select count(*) into n from public.players;
  if n <> 0 then raise exception '% player row(s) remain', n; end if;

  select count(*) into n from public.teams where manager is not null;
  if n <> 0 then raise exception '% manager(s) remain', n; end if;

  select count(*) into n from public.match_events;
  if n <> 0 then raise exception '% match event(s) remain', n; end if;

  select count(*) into n from public.matches where status <> 'scheduled';
  if n <> 0 then raise exception '% match(es) not back to scheduled', n; end if;

  -- The clubs themselves, their crests, colours and labels are untouched.
  select count(*) into n from public.teams;
  if n <> 8 then raise exception 'expected 8 clubs to survive, found %', n; end if;
  select count(*) into n from public.teams where colour is null or short_label is null;
  if n <> 0 then raise exception '% club(s) lost a colour or label', n; end if;

  -- And the fixtures are all still there.
  select count(*) into n from public.matches;
  if n <> 15 then raise exception 'expected 15 fixtures to survive, found %', n; end if;
end
$do$;

commit;
