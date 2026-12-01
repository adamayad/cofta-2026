-- 0059 — COSTA 2026 enters the archive.
--        Played 28 November 2026. Brighton beat Golders Green 3–2 in the final.
--
-- SOURCE. Twenty-three screenshots of the tournament app's pages, sent by Adam
-- in two batches on 1 December: all twenty-one league matches, the league
-- table and the knockout bracket. The final's score is Adam's (the bracket
-- page shows no scores); the semi-final scores are not known to anyone here.
--
-- ── FORMAT ───────────────────────────────────────────────────────────
-- Seven clubs, one round-robin league of 21 matches, then semi-finals 1st v
-- 4th and 2nd v 3rd and a final. The bracket shows Brighton v Croydon and
-- Worthing v Golders Green; Brighton and Golders Green reached the final, so
-- each semi-final's winner is known even though its score is not. Those two
-- go in the way 0049/0050 stored semi-finals with no score: winner and loser,
-- no orientation, a gap note — never a guessed scoreline.
--
-- ── WHAT THE SOURCE GIVES ────────────────────────────────────────────
-- Every named goal sits under a club. No minutes, no venue, no cards, no
-- players of the match. A boot-and-ball icon appears twice beside a player
-- who did not score in that match while a team-mate did — read as an ASSIST,
-- the app's usual mark for one, and noted on the row.
--
-- The league table shows P, W, D, L and Pts only — not even GD. GF and GA go
-- in gf_derived/ga_derived, GD is left null, and archTable now computes GD
-- from the derived pair and says so, rather than claiming a published GD.
-- Every published figure is asserted against the results below.
--
-- ── UNNAMED GOALS ────────────────────────────────────────────────────
-- 21 goals have a club and no scorer: every Golders Green goal in a match
-- with events (18), one Hove goal and two Kidane Mihret goals. Stored with
-- the club and no player, flagged `scorer_not_displayed`, match `partial`,
-- the same treatment as COFTA 2026's unnamed St George goal (0056). Every
-- league match with events then adds up to its score, per side.
--
-- GOLDERS GREEN 3–0 KIDANE MIHRET SHOWS NO GOALS AT ALL. Its line-up names
-- Ebi, Jack Brennan and Mark Louis with no event against any of them. Three
-- names for three goals is suggestive and is NOT a record, and a 3–0 with no
-- events is also what a forfeit looks like. Stored score-only, nobody
-- credited; asked as Q15.
--
-- ── NAMES (Adam's rulings, 1 December) ───────────────────────────────
--   Stavros            → Stavros Akriviadis (Brighton)
--   Giorgio, Oukeen,   → Giorgio Shokralla, Oukeen Asad, Leon Lawandi —
--   Leon (Worthing)      Brighton players in earlier editions, Worthing here
--   Amanuel Taragekn   → Amanuel Tarkegn (Hounslow)
--   Peter (Worthing)   → Peter Barkoci, the Brighton player — "they are the same"
-- And on the established rule (same surname or a plain short form, same club):
--   Adrian Bogdahdy → Adrian Boghdady · Nathaniel Genene → Natinael Genene ·
--   Abanoub F → Abanob Fakhory · Alessio → Alessio Saleh.
-- "Keyro" (Brighton) is NOT tied to Keyroulos Fakhory: no ruling, and a
-- first name alone is not enough. Stored as himself.
--
-- ── NO AWARDS ARE KNOWN. ─────────────────────────────────────────────
-- The goalscorer board is derived from the events and Demas Ramsis leads it
-- on 14, so by the 2026-08-21 ruling (topping the board counts as the boot)
-- Brighton's cabinet shows a golden boot. Flagged on the row: 21 goals are
-- unnamed, 18 of them Golders Green's, so the board is the events' answer and
-- not a confirmed award.
--
-- ARCHIVE_V moves to v21.

begin;

create temp table _c (code text primary key, id uuid not null);
insert into _c values
  ('bri',  '4b5ef0e2-895c-5466-a254-704f8e08396b'),
  ('wor',  'f427c65b-cb87-5a3b-81e8-6809e4d8563f'),
  ('gg',   '98a9121a-bb83-5462-aebd-41fe0ce8fd67'),
  ('cro',  '80c0d7d3-0edc-5643-862f-ed24b3bf1c06'),
  ('smpk', 'c6f72270-d9ee-53e7-90fb-83a890734bc9'),
  ('km',   'b264c0c7-aa42-50cc-a656-c45932ae5ea3'),
  ('hove', '5502dfc6-8f14-5f28-b906-f21ed9f3ac8d');

insert into public.archive_editions
  (id, competition, year, display_name, category, date_start, date_end, venue, format,
   team_count, match_count, champion_team_id, runner_up_team_id, final_summary,
   data_confidence, source, notes)
values
  ('costa-2026', 'COSTA', 2026, 'COSTA 2026', 'men', '2026-11-28', null, null,
   'Seven teams in a single round-robin league, then semi-finals (1st v 4th, 2nd v 3rd) and a final',
   7, 24,
   (select id from _c where code = 'bri'), (select id from _c where code = 'gg'),
   'Anba Abraam, Brighton 3-2 Archangel Michael, Golders Green',
   'full',
   'Tournament app match pages, league table and knockout bracket, 23 screenshots (Adam, 1 December 2026); final score organiser-supplied',
   jsonb_build_object(
     'competition_note', 'Golders Green finished third ahead of Croydon on 11 points each. Croydon won the meeting between them 2-1; Golders Green had the better goal difference, +13 to +7.',
     'known_gaps', jsonb_build_array(
       'The semi-final scores are not recorded, only who went through.',
       'The final''s scorers are not recorded.',
       'Golders Green have no scorer displayed for any goal, and their 3-0 against Kidane Mihret displays no goals at all.',
       'Three more goals have no scorer displayed: one Hove, two Kidane Mihret.',
       'The knockout dates, the venue and all minutes are not displayed, nor the kick-off time of Golders Green 10-1 Hove.',
       'The source table shows P, W, D, L and Pts only; GF, GA and GD are computed from the fixtures.',
       'Two assists are displayed and no others. No cards, players of the match or awards are recorded.')))
on conflict (id) do nothing;

insert into public.archive_edition_teams (edition_id, team_id)
select 'costa-2026', id from _c on conflict do nothing;

insert into public.archive_groups (id, edition_id, name)
values ('costa-2026::League', 'costa-2026', 'League') on conflict (id) do nothing;

insert into public.archive_standings
  (group_id, position, team_id, p, w, d, l, gf, ga, gd, pts, gf_derived, ga_derived, note)
select 'costa-2026::League', pos, (select id from _c where code = c), 6, w, d, l, null, null, null, pts, gf, ga, null
from (values
  (1, 'bri',  4, 1, 1, 13, 34, 11),
  (2, 'wor',  3, 3, 0, 12, 19,  7),
  (3, 'gg',   3, 2, 1, 11, 21,  8),
  (4, 'cro',  3, 2, 1, 11, 17, 10),
  (5, 'smpk', 1, 2, 3,  5, 18, 19),
  (6, 'km',   1, 2, 3,  5, 14, 15),
  (7, 'hove', 0, 0, 6,  0,  7, 60)
) s(pos, c, w, d, l, pts, gf, ga)
on conflict do nothing;

insert into public.archive_matches
  (id, edition_id, stage, group_name, round, label, match_date, kickoff_time, pitch, venue,
   home_team_id, away_team_id, home_score, away_score, decided_by, events_status, gap_note, notes)
select id, 'costa-2026', 'league', 'League', null, null, '2026-11-28'::date, ko, null, null,
       (select _c.id from _c where code = h), (select _c.id from _c where code = a),
       hs, aws, null, st, gap, '{}'::jsonb
from (values
  ('COSTA26-L01', '12:00', 'cro',  'wor',  1,  1, 'complete', null),
  ('COSTA26-L02', '12:00', 'smpk', 'hove', 9,  2, 'complete', null),
  ('COSTA26-L03', '12:30', 'km',   'cro',  0,  2, 'complete', null),
  ('COSTA26-L04', '12:30', 'gg',   'bri',  2,  2, 'partial',  'Both Golders Green goals are displayed without a scorer.'),
  ('COSTA26-L05', '13:00', 'bri',  'hove', 16, 0, 'complete', null),
  ('COSTA26-L06', '13:00', 'smpk', 'wor',  1,  3, 'complete', null),
  ('COSTA26-L07', '13:30', 'cro',  'gg',   2,  1, 'partial',  'Golders Green''s goal is displayed without a scorer.'),
  ('COSTA26-L08', '13:30', 'km',   'hove', 9,  2, 'complete', null),
  ('COSTA26-L09', '14:00', 'wor',  'km',   1,  1, 'complete', null),
  ('COSTA26-L10', '14:00', 'bri',  'smpk', 5,  1, 'complete', null),
  ('COSTA26-L11', '14:30', 'hove', 'cro',  0,  6, 'complete', null),
  ('COSTA26-L12', '14:30', 'gg',   'wor',  1,  1, 'partial',  'Golders Green''s goal is displayed without a scorer.'),
  ('COSTA26-L13', '15:00', 'gg',   'smpk', 4,  2, 'partial',  'None of Golders Green''s four goals has a scorer displayed.'),
  ('COSTA26-L14', '15:00', 'bri',  'km',   5,  2, 'complete', null),
  ('COSTA26-L15', '15:30', 'cro',  'bri',  3,  5, 'complete', null),
  ('COSTA26-L16', '15:30', 'wor',  'hove', 10, 2, 'partial',  'One of Hove''s two goals has no scorer displayed.'),
  ('COSTA26-L17', '16:00', 'smpk', 'km',   2,  2, 'partial',  'Neither Kidane Mihret goal has a scorer displayed.'),
  ('COSTA26-L18', '16:30', 'cro',  'smpk', 3,  3, 'complete', null),
  ('COSTA26-L19', '16:30', 'bri',  'wor',  1,  3, 'complete', null),
  ('COSTA26-L20', '17:00', 'gg',   'km',   3,  0, 'score_only',
     'No goals are displayed. The line-up names Ebi, Jack Brennan and Mark Louis for Golders Green without any event against them, so no scorer is inferred; whether this was a forfeit is not stated.'),
  ('COSTA26-L21', null,    'gg',   'hove', 10, 1, 'partial',
     'Golders Green''s ten goals are not displayed; Hove''s one is. The kick-off time is not shown.')
) m(id, ko, h, a, hs, aws, st, gap)
on conflict (id) do nothing;

-- the knockouts
insert into public.archive_matches
  (id, edition_id, stage, group_name, round, label, match_date, kickoff_time, pitch, venue,
   home_team_id, away_team_id, home_score, away_score, decided_by, events_status, gap_note, notes,
   winner_team_id, loser_team_id)
values
  ('COSTA26-SF1', 'costa-2026', 'semi_final', null, null, 'Semi-final 1 (1st v 4th)', null, null, null, null,
   null, null, null, null, null, 'partial',
   'The score is not recorded. Brighton went on to the final, so they won.',
   '{"winner": "Brighton", "loser": "Croydon"}'::jsonb,
   (select id from _c where code = 'bri'), (select id from _c where code = 'cro')),
  ('COSTA26-SF2', 'costa-2026', 'semi_final', null, null, 'Semi-final 2 (2nd v 3rd)', null, null, null, null,
   null, null, null, null, null, 'partial',
   'The score is not recorded. Golders Green went on to the final, so they won.',
   '{"winner": "Golders Green", "loser": "Worthing"}'::jsonb,
   (select id from _c where code = 'gg'), (select id from _c where code = 'wor')),
  ('COSTA26-FINAL', 'costa-2026', 'final', null, null, null, null, null, null, null,
   (select id from _c where code = 'bri'), (select id from _c where code = 'gg'), 3, 2, null, 'score_only',
   'Score organiser-supplied; the scorers are not recorded. Sides follow the bracket, Semi-final 1''s winner first.',
   '{}'::jsonb, null, null)
on conflict (id) do nothing;

-- events: one values row per scorer, expanded by `n`; null name = not displayed
insert into public.archive_match_events
  (match_id, seq, minute, team_id, player_name, player_canonical, event_type,
   assist_player, assist_canonical, event_source, flag, note)
select mid, row_number() over (partition by mid order by ord, g)::int, null,
       (select id from _c where code = c), pn, pc, 'goal', ap, ap, null,
       case when pn is null then 'scorer_not_displayed' end,
       case when ap is not null then 'assist read from the boot-and-ball icon' end
from (values
  ('COSTA26-L01', 1, 'wor',  'Sam Botrous',       'Sam Botrous',        1, null),
  ('COSTA26-L01', 2, 'cro',  'Matthew Fattas',    'Matthew Fattas',     1, 'Efe Opone'),
  ('COSTA26-L02', 1, 'smpk', 'Adrian Bogdahdy',   'Adrian Boghdady',    1, null),
  ('COSTA26-L02', 2, 'smpk', 'Amanuel Taragekn',  'Amanuel Tarkegn',    1, null),
  ('COSTA26-L02', 3, 'smpk', 'Daniel Kyriacou',   'Daniel Kyriacou',    1, null),
  ('COSTA26-L02', 4, 'smpk', 'George Coutlakis',  'George Coutlakis',   4, null),
  ('COSTA26-L02', 5, 'smpk', 'George Gamil',      'George Gamil',       2, null),
  ('COSTA26-L02', 6, 'hove', 'Emad Faltaous',     'Emad Faltaous',      1, null),
  ('COSTA26-L02', 7, 'hove', 'Girgis Kozman',     'Girgis Kozman',      1, null),
  ('COSTA26-L03', 1, 'cro',  'Nico',              'Nico',               1, null),
  ('COSTA26-L03', 2, 'cro',  'Michael Dryas',     'Michael Dryas',      1, null),
  ('COSTA26-L04', 1, 'bri',  'Ham',               'Ham',                1, null),
  ('COSTA26-L04', 2, 'bri',  'Demas Ramsis',      'Demas Ramsis',       1, null),
  ('COSTA26-L04', 3, 'gg',   null,                null,                 2, null),
  ('COSTA26-L05', 1, 'bri',  'Alessio',           'Alessio Saleh',      1, null),
  ('COSTA26-L05', 2, 'bri',  'Demas Ramsis',      'Demas Ramsis',       6, null),
  ('COSTA26-L05', 3, 'bri',  'Stavros',           'Stavros Akriviadis', 9, null),
  ('COSTA26-L06', 1, 'wor',  'Giorgio',           'Giorgio Shokralla',  1, null),
  ('COSTA26-L06', 2, 'wor',  'Sam Botrous',       'Sam Botrous',        1, null),
  ('COSTA26-L06', 3, 'wor',  'Oukeen',            'Oukeen Asad',        1, null),
  ('COSTA26-L06', 4, 'smpk', 'Nathaniel Genene',  'Natinael Genene',    1, 'George Coutlakis'),
  ('COSTA26-L07', 1, 'gg',   null,                null,                 1, null),
  ('COSTA26-L07', 2, 'cro',  'Amir Selim',        'Amir Selim',         1, null),
  ('COSTA26-L07', 3, 'cro',  'Nico',              'Nico',               1, null),
  ('COSTA26-L08', 1, 'km',   'Alem Mulugeta',     'Alem Mulugeta',      2, null),
  ('COSTA26-L08', 2, 'km',   'Lewi Iseias Aron',  'Lewi Iseias Aron',   1, null),
  ('COSTA26-L08', 3, 'km',   'Meron Abraham',     'Meron Abraham',      1, null),
  ('COSTA26-L08', 4, 'km',   'Nathaniel Ghebru',  'Nathaniel Ghebru',   1, null),
  ('COSTA26-L08', 5, 'km',   'Shiraq Seyoum',     'Shiraq Seyoum',      3, null),
  ('COSTA26-L08', 6, 'km',   'Victor Ewa',        'Victor Ewa',         1, null),
  ('COSTA26-L08', 7, 'hove', 'Bishoy Habib',      'Bishoy Habib',       1, null),
  ('COSTA26-L08', 8, 'hove', 'Emad Faltaous',     'Emad Faltaous',      1, null),
  ('COSTA26-L09', 1, 'wor',  'Peter',             'Peter Barkoci',      1, null),
  ('COSTA26-L09', 2, 'km',   'Meron Abraham',     'Meron Abraham',      1, null),
  ('COSTA26-L10', 1, 'smpk', 'Adrian Bogdahdy',   'Adrian Boghdady',    1, null),
  ('COSTA26-L10', 2, 'bri',  'Stavros',           'Stavros Akriviadis', 2, null),
  ('COSTA26-L10', 3, 'bri',  'Demas Ramsis',      'Demas Ramsis',       3, null),
  ('COSTA26-L11', 1, 'cro',  'Michael Dryas',     'Michael Dryas',      1, null),
  ('COSTA26-L11', 2, 'cro',  'Andreas Theophilou','Andreas Theophilou', 1, null),
  ('COSTA26-L11', 3, 'cro',  'Efe Opone',         'Efe Opone',          2, null),
  ('COSTA26-L11', 4, 'cro',  'Meena Tadross',     'Meena Tadross',      2, null),
  ('COSTA26-L12', 1, 'gg',   null,                null,                 1, null),
  ('COSTA26-L12', 2, 'wor',  'Giorgio',           'Giorgio Shokralla',  1, null),
  ('COSTA26-L13', 1, 'smpk', 'Amanuel Taragekn',  'Amanuel Tarkegn',    1, null),
  ('COSTA26-L13', 2, 'smpk', 'George Coutlakis',  'George Coutlakis',   1, null),
  ('COSTA26-L13', 3, 'gg',   null,                null,                 4, null),
  ('COSTA26-L14', 1, 'bri',  'Abanoub F',         'Abanob Fakhory',     2, null),
  ('COSTA26-L14', 2, 'bri',  'Demas Ramsis',      'Demas Ramsis',       2, null),
  ('COSTA26-L14', 3, 'bri',  'Giovanni',          'Giovanni',           1, null),
  ('COSTA26-L14', 4, 'km',   'Meron Abraham',     'Meron Abraham',      1, null),
  ('COSTA26-L14', 5, 'km',   'Victor Ewa',        'Victor Ewa',         1, null),
  ('COSTA26-L15', 1, 'cro',  'John Halaka',       'John Halaka',        1, null),
  ('COSTA26-L15', 2, 'cro',  'Anthony Daniel',    'Anthony Daniel',     2, null),
  ('COSTA26-L15', 3, 'bri',  'Demas Ramsis',      'Demas Ramsis',       2, null),
  ('COSTA26-L15', 4, 'bri',  'Abanoub F',         'Abanob Fakhory',     3, null),
  ('COSTA26-L16', 1, 'wor',  'Giorgio',           'Giorgio Shokralla',  1, null),
  ('COSTA26-L16', 2, 'wor',  'Leon',              'Leon Lawandi',       1, null),
  ('COSTA26-L16', 3, 'wor',  'Oukeen',            'Oukeen Asad',        6, null),
  ('COSTA26-L16', 4, 'wor',  'Sam Ramsis',        'Sam Ramsis',         2, null),
  ('COSTA26-L16', 5, 'hove', 'John Saad',         'John Saad',          1, null),
  ('COSTA26-L16', 6, 'hove', null,                null,                 1, null),
  ('COSTA26-L17', 1, 'smpk', 'George Coutlakis',  'George Coutlakis',   1, null),
  ('COSTA26-L17', 2, 'smpk', 'Amanuel Taragekn',  'Amanuel Tarkegn',    1, null),
  ('COSTA26-L17', 3, 'km',   null,                null,                 2, null),
  ('COSTA26-L18', 1, 'cro',  'Nico',              'Nico',               2, null),
  ('COSTA26-L18', 2, 'cro',  'Efe Opone',         'Efe Opone',          1, null),
  ('COSTA26-L18', 3, 'smpk', 'Amanuel Taragekn',  'Amanuel Tarkegn',    2, null),
  ('COSTA26-L18', 4, 'smpk', 'George Coutlakis',  'George Coutlakis',   1, null),
  ('COSTA26-L19', 1, 'wor',  'Sam Botrous',       'Sam Botrous',        1, null),
  ('COSTA26-L19', 2, 'wor',  'Oukeen',            'Oukeen Asad',        2, null),
  ('COSTA26-L19', 3, 'bri',  'Keyro',             'Keyro',              1, null),
  ('COSTA26-L21', 1, 'hove', 'Anglo Abdelmalik',  'Anglo Abdelmalik',   1, null),
  ('COSTA26-L21', 2, 'gg',   null,                null,                10, null)
) e(mid, ord, c, pn, pc, n, ap)
cross join lateral generate_series(1, e.n) g
where not exists (select 1 from public.archive_match_events x where x.match_id like 'COSTA26-%');

-- the derived goalscorer board
insert into public.archive_leaderboards
  (edition_id, board_type, rank, player_name, player_canonical, team_id, value,
   value_source, is_canonical, flag)
select 'costa-2026', 'goalscorer',
       row_number() over (order by count(*) desc, e.player_canonical)::int,
       e.player_canonical, e.player_canonical, e.team_id, count(*)::int,
       'derived_from_events', true, null
from public.archive_match_events e
where e.match_id like 'COSTA26-%' and e.event_type = 'goal' and e.player_canonical is not null
group by e.player_canonical, e.team_id
having not exists (select 1 from public.archive_leaderboards x where x.edition_id = 'costa-2026');

update public.archive_leaderboards
   set flag = 'derived from events; 21 goals have no scorer displayed, 18 of them Golders Green''s; no award recorded'
 where edition_id = 'costa-2026' and board_type = 'goalscorer' and rank = 1;

-- player registry: the new source spellings join their players...
update public.archive_players p
   set variants = array(select distinct unnest(p.variants || array[v.variant]))
  from (values ('Adrian Boghdady',    'Adrian Bogdahdy'),
               ('Amanuel Tarkegn',    'Amanuel Taragekn'),
               ('Natinael Genene',    'Nathaniel Genene'),
               ('Abanob Fakhory',     'Abanoub F'),
               ('Alessio Saleh',      'Alessio'),
               ('Stavros Akriviadis', 'Stavros'),
               ('Giorgio Shokralla',  'Giorgio'),
               ('Oukeen Asad',        'Oukeen'),
               ('Leon Lawandi',       'Leon')) v(canonical, variant)
 where p.canonical_name = v.canonical;

-- ...and everyone else gets a row
insert into public.archive_players (id, canonical_name, variants, confidence, rationale)
select extensions.uuid_generate_v5(extensions.uuid_ns_dns(), 'archive_player:' || n.name),
       n.name, array[n.name]::text[], null, null
from (select distinct player_canonical as name from public.archive_match_events
       where match_id like 'COSTA26-%' and player_canonical is not null
      union
      select distinct assist_canonical from public.archive_match_events
       where match_id like 'COSTA26-%' and assist_canonical is not null) n
where not exists (select 1 from public.archive_players p where p.canonical_name = n.name);

drop table _c;

-- ── checks ──────────────────────────────────────────────────────────────
do $do$
declare n int; x int; y int;
begin
  select count(*) into n from public.archive_edition_teams where edition_id = 'costa-2026';
  if n <> 7 then raise exception 'expected 7 entrants, found %', n; end if;
  select count(*) into n from public.archive_matches where edition_id = 'costa-2026';
  if n <> 24 then raise exception 'expected 24 matches, found %', n; end if;

  -- a true round robin: every pair of the seven meets exactly once
  select count(*) into n from (
    select least(home_team_id::text, away_team_id::text) a, greatest(home_team_id::text, away_team_id::text) b
      from public.archive_matches where edition_id = 'costa-2026' and stage = 'league'
     group by 1, 2 having count(*) = 1) q;
  if n <> 21 then raise exception 'expected 21 distinct league pairings, found %', n; end if;

  -- every league match with events adds up to its score, per side
  select count(*) into n from public.archive_matches m
   where m.edition_id = 'costa-2026' and m.stage = 'league' and m.events_status <> 'score_only'
     and (m.home_score <> (select count(*) from public.archive_match_events e
                            where e.match_id = m.id and e.event_type = 'goal' and e.team_id = m.home_team_id)
       or m.away_score <> (select count(*) from public.archive_match_events e
                            where e.match_id = m.id and e.event_type = 'goal' and e.team_id = m.away_team_id));
  if n <> 0 then raise exception '% league match(es) where the goals do not add up', n; end if;

  -- partial means an unnamed goal, and complete means none
  select count(*) into n from public.archive_matches m
   where m.edition_id = 'costa-2026' and m.stage = 'league'
     and (m.events_status = 'partial') <> exists (select 1 from public.archive_match_events e
                                                   where e.match_id = m.id and e.player_name is null);
  if n <> 0 then raise exception '% match(es) marked partial/complete wrongly', n; end if;

  select count(*) filter (where player_name is not null), count(*) filter (where player_name is null)
    into x, y from public.archive_match_events where match_id like 'COSTA26-%';
  if x <> 106 or y <> 21 then raise exception 'expected 106 named and 21 unnamed goals, found % and %', x, y; end if;
  select count(*) into n from public.archive_match_events
   where match_id like 'COSTA26-%' and assist_player is not null;
  if n <> 2 then raise exception 'expected 2 assists, found %', n; end if;

  -- THE PUBLISHED TABLE AGREES WITH THE RESULTS, club by club
  select count(*) into n
    from public.archive_standings s
    join lateral (
      select count(*) filter (where gf > ga) w, count(*) filter (where gf = ga) d,
             count(*) filter (where gf < ga) l, sum(gf) gf, sum(ga) ga, count(*) p
        from (select case when m.home_team_id = s.team_id then m.home_score else m.away_score end gf,
                     case when m.home_team_id = s.team_id then m.away_score else m.home_score end ga
                from public.archive_matches m
               where m.edition_id = 'costa-2026' and m.stage = 'league'
                 and s.team_id in (m.home_team_id, m.away_team_id)) r) t on true
   where s.group_id = 'costa-2026::League'
     and (t.p <> s.p or t.w <> s.w or t.d <> s.d or t.l <> s.l or t.w * 3 + t.d <> s.pts
          or t.gf <> s.gf_derived or t.ga <> s.ga_derived);
  if n <> 0 then raise exception '% standings row(s) disagree with the results', n; end if;

  -- final and semis
  if (select t.city from public.archive_editions e join public.archive_teams t on t.id = e.champion_team_id
       where e.id = 'costa-2026') <> 'Brighton' then raise exception 'champion is not Brighton'; end if;
  if (select t.city from public.archive_editions e join public.archive_teams t on t.id = e.runner_up_team_id
       where e.id = 'costa-2026') <> 'Golders Green' then raise exception 'runner-up is not Golders Green'; end if;
  if exists (select 1 from public.archive_matches where id in ('COSTA26-SF1', 'COSTA26-SF2')
              and (home_score is not null or away_score is not null)) then
    raise exception 'a semi-final was given a score nobody supplied';
  end if;

  -- the forfeit-shaped 3-0 credits nobody
  if exists (select 1 from public.archive_match_events where match_id = 'COSTA26-L20') then
    raise exception 'Golders Green 3-0 Kidane Mihret must carry no events (Q15)';
  end if;

  -- the board totals the named goals, and is led by the events' top scorer
  select sum(value) into n from public.archive_leaderboards where edition_id = 'costa-2026';
  if n <> 106 then raise exception 'board totals %, expected 106', n; end if;
  if (select player_canonical from public.archive_leaderboards
       where edition_id = 'costa-2026' and rank = 1) <> 'Demas Ramsis' then
    raise exception 'board rank 1 is not Demas Ramsis';
  end if;

  -- rulings applied: no first-name-only identity survives where a ruling merged it
  if exists (select 1 from public.archive_match_events where match_id like 'COSTA26-%'
              and player_canonical in ('Stavros', 'Giorgio', 'Oukeen', 'Leon', 'Peter', 'Alessio',
                                       'Abanoub F', 'Adrian Bogdahdy', 'Amanuel Taragekn', 'Nathaniel Genene')) then
    raise exception 'a source spelling was stored as an identity';
  end if;
  -- Natinael Genene (Hounslow) and Nathaniel Ghebru (Kidane Mihret) stay two people
  if (select count(distinct player_canonical) from public.archive_match_events
       where match_id like 'COSTA26-%' and player_name like 'Nathaniel %') <> 2 then
    raise exception 'the two Nathaniels have been merged';
  end if;
  -- Keyro was not tied to anyone
  if exists (select 1 from public.archive_match_events where player_name = 'Keyro' and player_canonical <> 'Keyro') then
    raise exception 'Keyro was merged without a ruling';
  end if;

  select count(*) into n from (
    select player_canonical c from public.archive_match_events where match_id like 'COSTA26-%'
    union select assist_canonical from public.archive_match_events where match_id like 'COSTA26-%') q
   left join public.archive_players p on p.canonical_name = q.c
   where q.c is not null and p.id is null;
  if n <> 0 then raise exception '% COSTA 2026 name(s) missing from the registry', n; end if;
end
$do$;

commit;
