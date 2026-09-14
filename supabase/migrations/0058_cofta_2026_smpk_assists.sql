-- 0058 — COFTA 2026: Pope Kyrillos's five assists, organiser-supplied.
--        Adam, 14 September 2026. The tourneyhub pages show no assists at all,
--        and these are the only ones known for the edition ("idk the rest").
--
--   Kidane Mihret 3–1 Pope Kyrillos   Natinael Genene   ← George Coutlakis
--   St George 2–1 Pope Kyrillos       George Coutlakis  ← Nahum Bekele
--   Golders Green 3–3 Pope Kyrillos   Pavly Makar       ← Patrick Koutlakis
--                                     Youssif Zaki      ← Bishoy Salib
--                                     Alex Hebeish      ← Youssif Zaki
--
-- Written onto the existing goal rows by match and scorer, never by event id.
-- `note` records where the assist came from, because the goal itself came from
-- tourneyhub and the assist did not — the same provenance split D7 records for
-- CONAFA 2026.
--
-- SPELLINGS. Bishoy Salib is already in the registry, at this club, from
-- CONAFA 2026. "Patrick KOUTLAKIS" is written as given, with a K: the archive
-- already holds both spellings at this club — George Coutlakis and Oti
-- Koutlakis — so the K is not a slip to correct, and merging the family onto
-- one spelling would be a decision about three people, not a side effect of
-- adding one assist. Nahum Bekele and Patrick Koutlakis are new names.
--
-- NO ASSISTS BOARD. Five assists from one club of seven would render as a
-- complete-looking leaderboard that is really one club's. They count on the
-- Pope Kyrillos club page's Players list, which is per-club and honest about
-- it. known_gaps is rewritten: "No assists are displayed" is no longer the
-- whole truth.
--
-- ARCHIVE_V moves to v20.

begin;

update public.archive_match_events e
   set assist_player = v.assist, assist_canonical = v.assist,
       note = 'assist organiser-supplied, not from tourneyhub'
  from (values
    ('COFTA26-A-R2', 'Natina''el Genene', 'George Coutlakis'),
    ('COFTA26-A-R4', 'George Coutlakis',  'Nahum Bekele'),
    ('COFTA26-A-R5', 'Pavly Makar',       'Patrick Koutlakis'),
    ('COFTA26-A-R5', 'Youssif Zaki',      'Bishoy Salib'),
    ('COFTA26-A-R5', 'Alex Hebeish',      'Youssif Zaki')
  ) v(match_id, scorer, assist)
 where e.match_id = v.match_id and e.player_name = v.scorer and e.event_type = 'goal'
   and e.assist_player is null;

insert into public.archive_players (id, canonical_name, variants, confidence, rationale)
select extensions.uuid_generate_v5(extensions.uuid_ns_dns(), 'archive_player:' || n), n, array[n]::text[], null, null
from unnest(array['Nahum Bekele', 'Patrick Koutlakis']) n
where not exists (select 1 from public.archive_players p where p.canonical_name = n);

update public.archive_editions
   set notes = jsonb_set(notes, '{known_gaps}',
     '["No minutes are displayed for any event.",
       "No venue or pitch is displayed.",
       "The source displays no assists. Pope Kyrillos''s five were supplied by the organiser; no other club''s assists are known.",
       "St George 2-1 Pope Kyrillos: one of St George''s goals has no scorer displayed.",
       "St Shenouda 0-3 St Anthony was a forfeit, so its three goals have no scorers by design.",
       "The source standings display GD but not GF or GA; those two columns are computed from the fixtures."]'::jsonb)
 where id = 'cofta-2026';

do $do$
declare n int;
begin
  select count(*) into n from public.archive_match_events e
    join public.archive_teams t on t.id = e.team_id
   where e.match_id like 'COFTA26-%' and e.assist_player is not null;
  if n <> 5 then raise exception 'expected 5 assists, found %', n; end if;

  -- every one is on a Pope Kyrillos goal, and nobody assists themselves
  select count(*) into n from public.archive_match_events e
    join public.archive_teams t on t.id = e.team_id
   where e.match_id like 'COFTA26-%' and e.assist_player is not null
     and (t.live_team_id <> 'smpk' or t.parent_club is not null
          or e.event_type <> 'goal' or e.assist_canonical = e.player_canonical);
  if n <> 0 then raise exception '% assist(s) landed on the wrong goal', n; end if;

  -- Youssif Zaki both scored and assisted in the same match, on different goals
  if not exists (select 1 from public.archive_match_events
                  where match_id = 'COFTA26-A-R5' and player_name = 'Alex Hebeish'
                    and assist_canonical = 'Youssif Zaki') then
    raise exception 'Hebeish assist missing';
  end if;

  select count(*) into n from public.archive_players
   where canonical_name in ('Nahum Bekele', 'Patrick Koutlakis', 'Bishoy Salib', 'George Coutlakis', 'Youssif Zaki');
  if n <> 5 then raise exception 'expected all 5 assisters in the registry, found %', n; end if;

  if exists (select 1 from public.archive_editions
              where id = 'cofta-2026' and notes::text like '%"No assists are displayed."%') then
    raise exception 'known_gaps still claims no assists at all';
  end if;
  if exists (select 1 from public.archive_leaderboards
              where edition_id = 'cofta-2026' and board_type = 'assists') then
    raise exception 'an assists board would pass one club off as the whole edition';
  end if;
end
$do$;

commit;
