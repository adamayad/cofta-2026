-- 0056 — COFTA 2026 enters the archive.
--        Played 12–13 September 2026. Brighton beat Rotherham 2–1 in the final.
--
-- SOURCE. The results were kept on tourneyhub.co.uk, not in this app: sixteen
-- screenshots (fifteen match pages and the league standings) taken by Adam on
-- 14 September. Everything below is transcribed from those pages and checked
-- twice against them. Three things are organiser-confirmed rather than read off
-- a screenshot: the awards, which the source does not show, and that
-- St Shenouda 0–3 St Anthony was a FORFEIT.
--
-- ── WHAT THE SOURCE GIVES AND WHAT IT DOESN'T ────────────────────────
-- Every event is listed under HOME or AWAY, so every goal, card and player of
-- the match has a club, taken from the page rather than inferred. There are no
-- minutes at all, no assists, and no venue or pitch. `minute` is null
-- throughout; archGoalGroups already shows an unminuted brace as "×2".
--
-- The standings show P W D L GD Pts and no GF/GA. The two columns go into
-- gf_derived / ga_derived — the Ark Cup precedent — so the History table greys
-- them and says they were computed. They reconcile exactly to the published GD
-- and are asserted to below.
--
-- ── THE FORFEIT ──────────────────────────────────────────────────────
-- St Shenouda 0–3 St Anthony has a 3–0 score and no goals, by design, so it
-- gets no goal events. `decided_by = 'forfeit'` records how the result came
-- about (nothing renders on it; only 'penalties' is special) and `notes.note`,
-- which archFixtureRow does render, tells a reader why three goals have no
-- scorer. The source still names a player of the match — Shaddy Farid — and
-- that is kept as shown rather than tidied away.
--
-- ── ONE GOAL WITH NO SCORER ──────────────────────────────────────────
-- St George 2–1 Pope Kyrillos names one St George scorer. The second goal is
-- stored with its club and no player, flagged `scorer_not_displayed`, and the
-- match is `partial`. That keeps the scorer columns adding up to the score and
-- shows "Unattributed" rather than silently dropping a goal.
--
-- ── KIDANE MIHRET, NEW TO THE ARCHIVE ────────────────────────────────
-- Their first edition, so they have no registry row. Created here under the
-- documented scheme uuidv5(DNS, 'archive_team:' || name with city) — the same
-- scheme 0026 and 0035 use, re-verified today by deriving East London's
-- existing id and getting ad74b633-… back. Linked to live id `km`, so the
-- History pages draw the live crest and colours like every other current club.
-- NOT the Hove row: Archangel Michael, Hove is a different club whose 2026
-- slot Kidane Mihret took, and it keeps its own id and history.
--
-- ── NAMES ────────────────────────────────────────────────────────────
-- `player_name` is the source's string; `player_canonical` the identity.
-- Four 2026 strings join players the registry already holds, each with the
-- identical surname at the same club:
--   Seb Chotuis       → Sebastian Chotuis   (Brighton)
--   Petr Barkoci      → Peter Barkoci       (Brighton)
--   Abanob Fakhoury   → Abanob Fakhory      (Brighton)
--   Natina'el Genene  → Natinael Genene     (Pope Kyrillos)
-- HELD BACK: "Faz Dad" (Rotherham) is plausibly Farhan Dad (Nottingham, CONAFA
-- 2026) — Faz is a usual short form of Farhan — but a nickname across two clubs
-- is exactly the pattern Q11 declined to merge. Stored as himself; Q14 in
-- tournament_archive.json asks.
-- Steven Chotuis is NOT Seb Chotuis: both appear, for the same club, in the
-- same edition.
--
-- ── THE AWARDS ───────────────────────────────────────────────────────
-- Organiser-confirmed, 14 September:
--   golden boot, SHARED    Demas Ramsis (Brighton) and "Mitch" — Mitch
--                          Robinson (Rotherham), the only Mitch in the 2026
--                          record
--   golden glove           Shaddy Farid (Rotherham)
--   player of the tourn.   Jack Brennan (Golders Green)
-- The golden glove goes in as its own award type, `golden_glove`, not as
-- `most_clean_sheets`: nobody said it was given for clean sheets, and the
-- label on the page would have claimed it was. model.js maps it to the same
-- golden_glove trophy.
--
-- THE GOLDEN BOOT DOES NOT FOLLOW FROM THE EVENTS (D9). Eight players have two
-- goals each. The awards stand — they are the organiser's — and the goalscorer
-- board is derived from the events with all eight on two. The two winners are
-- ranked first among the tied, DELIBERATELY: trophyCabinet treats a rank-1
-- board row as a golden boot for a club with no award, so ranking anyone else
-- first would hand a third club a trophy nobody gave it. Asserted below.
--
-- Ids: matches follow the COFTA25 pattern (COFTA26-A-R1 … COFTA26-FINAL).
-- Rounds are the six Saturday kick-off slots, one Group A and one Group B
-- match in each.
--
-- ARCHIVE_V moves to v18 with this migration.

begin;

-- ── clubs ─────────────────────────────────────────────────────────────
insert into public.archive_teams
  (id, canonical_name, short_name, aliases, merge_status, live_team_id, display, parent_club, city)
values
  ('b264c0c7-aa42-50cc-a656-c45932ae5ea3',
   'Kidane Mihret', 'Kidane Mihret',
   array['Kidane Mihret, Willesden', 'Kidane Mihret']::text[],
   'confirmed', 'km', null, null, 'Willesden')
on conflict (id) do nothing;

-- Every 2026 club resolved ONCE, by live id and never by name. Each live id
-- except km also carries a B team (parent_club set); those are excluded.
create temp table _c (code text primary key, id uuid not null);
insert into _c
select live_team_id, id from public.archive_teams
 where live_team_id in ('ste', 'gg', 'km', 'smpk', 'rot', 'bri', 'cro')
   and parent_club is null;

-- ── the edition ───────────────────────────────────────────────────────
insert into public.archive_editions
  (id, competition, year, display_name, category, date_start, date_end, venue, format,
   team_count, match_count, champion_team_id, runner_up_team_id, final_summary,
   data_confidence, source, notes)
values
  ('cofta-2026', 'COFTA', 2026, 'COFTA 2026', 'men', '2026-09-12', '2026-09-13', null,
   'Group A of four playing a single round-robin and Group B of three playing a double round-robin, then semi-finals and a final',
   7, 15,
   (select id from _c where code = 'bri'), (select id from _c where code = 'rot'),
   'Anba Abraam, Brighton 2-1 St Anthony, Rotherham',
   'full',
   'tourneyhub.co.uk match pages and league standings, 16 screenshots taken 14 September 2026 (held by Adam); awards and the forfeit organiser-confirmed',
   jsonb_build_object(
     'competition_full', 'Coptic Orthodox Football Tournament Association',
     'competition_note', 'Group B matches were played over 15-minute halves; Group A, the semi-finals and the final over 20.',
     'known_gaps', jsonb_build_array(
       'No minutes are displayed for any event.',
       'No venue or pitch is displayed.',
       'No assists are displayed.',
       'St George 2-1 Pope Kyrillos: one of St George''s goals has no scorer displayed.',
       'St Shenouda 0-3 St Anthony was a forfeit, so its three goals have no scorers by design.',
       'The source standings display GD but not GF or GA; those two columns are computed from the fixtures.')))
on conflict (id) do nothing;

insert into public.archive_edition_teams (edition_id, team_id)
select 'cofta-2026', id from _c
on conflict do nothing;

insert into public.archive_groups (id, edition_id, name) values
  ('cofta-2026::Group A', 'cofta-2026', 'Group A'),
  ('cofta-2026::Group B', 'cofta-2026', 'Group B')
on conflict (id) do nothing;

insert into public.archive_standings
  (group_id, position, team_id, p, w, d, l, gf, ga, gd, pts, gf_derived, ga_derived, note)
select g, pos, (select id from _c where code = c), p, w, d, l, null, null, gd, pts, gf, ga, null
from (values
  ('cofta-2026::Group A', 1, 'ste',  3, 2, 1, 0,  2,  7, 3, 1),
  ('cofta-2026::Group A', 2, 'gg',   3, 1, 2, 0,  1,  5, 4, 3),
  ('cofta-2026::Group A', 3, 'km',   3, 1, 0, 2,  0,  3, 3, 3),
  ('cofta-2026::Group A', 4, 'smpk', 3, 0, 1, 2, -3,  1, 5, 8),
  ('cofta-2026::Group B', 1, 'rot',  4, 4, 0, 0,  7, 12, 7, 0),
  ('cofta-2026::Group B', 2, 'bri',  4, 1, 1, 2, -1,  4, 1, 2),
  ('cofta-2026::Group B', 3, 'cro',  4, 0, 1, 3, -6,  1, 0, 6)
) s(g, pos, c, p, w, d, l, gd, pts, gf, ga)
on conflict do nothing;

-- ── matches ───────────────────────────────────────────────────────────
insert into public.archive_matches
  (id, edition_id, stage, group_name, round, label, match_date, kickoff_time, pitch, venue,
   home_team_id, away_team_id, home_score, away_score, decided_by, events_status, gap_note, notes)
select id, 'cofta-2026', stage, grp, rnd, null, dt::date, ko, null, null,
       (select _c.id from _c where code = h), (select _c.id from _c where code = a),
       hs, aws, dec, st, gap, coalesce(nt, '{}'::jsonb)
from (values
  ('COFTA26-A-R1',  'group', 'Group A', 1, '2026-09-12', '10:30', 'gg',  'ste',  0, 0, null, 'complete', null, null),
  ('COFTA26-B-R1',  'group', 'Group B', 1, '2026-09-12', '10:30', 'bri', 'cro',  1, 0, null, 'complete', null, null),
  ('COFTA26-A-R2',  'group', 'Group A', 2, '2026-09-12', '11:30', 'km',  'smpk', 3, 1, null, 'complete', null, null),
  ('COFTA26-B-R2',  'group', 'Group B', 2, '2026-09-12', '11:30', 'cro', 'rot',  0, 2, null, 'complete', null, null),
  ('COFTA26-A-R3',  'group', 'Group A', 3, '2026-09-12', '12:30', 'gg',  'km',   1, 0, null, 'complete', null, null),
  ('COFTA26-B-R3',  'group', 'Group B', 3, '2026-09-12', '12:30', 'bri', 'rot',  0, 1, null, 'complete', null, null),
  ('COFTA26-A-R4',  'group', 'Group A', 4, '2026-09-12', '14:00', 'ste', 'smpk', 2, 1, null, 'partial',
     'St George scored twice but the source names one scorer. The second goal is stored without a player.', null),
  ('COFTA26-B-R4',  'group', 'Group B', 4, '2026-09-12', '14:00', 'bri', 'cro',  0, 0, null, 'complete', null, null),
  ('COFTA26-A-R5',  'group', 'Group A', 5, '2026-09-12', '15:00', 'gg',  'smpk', 3, 3, null, 'complete', null, null),
  ('COFTA26-B-R5',  'group', 'Group B', 5, '2026-09-12', '15:00', 'cro', 'rot',  0, 3, 'forfeit', 'complete', null,
     jsonb_build_object('note', 'Forfeit: St Shenouda forfeited and St Anthony were awarded the match 3–0. No goals were scored, so none are recorded; the source still names a player of the match.')),
  ('COFTA26-A-R6',  'group', 'Group A', 6, '2026-09-12', '16:00', 'ste', 'km',   1, 0, null, 'complete', null, null),
  ('COFTA26-B-R6',  'group', 'Group B', 6, '2026-09-12', '16:00', 'bri', 'rot',  0, 1, null, 'complete', null, null),
  ('COFTA26-SF1',   'semi_final', null, null, '2026-09-13', '14:00', 'ste', 'bri',  0, 5, null, 'complete', null, null),
  ('COFTA26-SF2',   'semi_final', null, null, '2026-09-13', '15:00', 'rot', 'gg',   5, 0, null, 'complete', null, null),
  ('COFTA26-FINAL', 'final',      null, null, '2026-09-13', '16:00', 'bri', 'rot',  2, 1, null, 'complete', null, null)
) m(id, stage, grp, rnd, dt, ko, h, a, hs, aws, dec, st, gap, nt)
on conflict (id) do nothing;

-- ── events, in the order each page lists them (home column, then away) ──
insert into public.archive_match_events
  (match_id, seq, minute, team_id, player_name, player_canonical, event_type,
   assist_player, assist_canonical, event_source, flag, note)
select mid, seq, null, (select id from _c where code = c), pn, pc, et, null, null, null, fl, null
from (values
  ('COFTA26-A-R1',  1, 'gg',   'Simon Fakhouri',         'Simon Fakhouri',         'yellow_card', null),
  ('COFTA26-A-R2',  1, 'km',   'Yoel Samuel',            'Yoel Samuel',            'goal', null),
  ('COFTA26-A-R2',  2, 'km',   'Nathaniel Ghebru',       'Nathaniel Ghebru',       'goal', null),
  ('COFTA26-A-R2',  3, 'km',   'Lueol Workneh',          'Lueol Workneh',          'goal', null),
  ('COFTA26-A-R2',  4, 'smpk', 'Natina''el Genene',      'Natinael Genene',        'goal', null),
  ('COFTA26-A-R3',  1, 'gg',   'Jack Brennan',           'Jack Brennan',           'goal', null),
  ('COFTA26-A-R4',  1, 'ste',  'Julian Navanathan',      'Julian Navanathan',      'goal', null),
  ('COFTA26-A-R4',  2, 'ste',  null,                     null,                     'goal', 'scorer_not_displayed'),
  ('COFTA26-A-R4',  3, 'smpk', 'George Coutlakis',       'George Coutlakis',       'goal', null),
  ('COFTA26-A-R5',  1, 'gg',   'Daniel Samaan',          'Daniel Samaan',          'goal', null),
  ('COFTA26-A-R5',  2, 'gg',   'Daniel Samaan',          'Daniel Samaan',          'goal', null),
  ('COFTA26-A-R5',  3, 'gg',   'Andrew Elnazir',         'Andrew Elnazir',         'goal', null),
  ('COFTA26-A-R5',  4, 'smpk', 'Pavly Makar',            'Pavly Makar',            'goal', null),
  ('COFTA26-A-R5',  5, 'smpk', 'Youssif Zaki',           'Youssif Zaki',           'goal', null),
  ('COFTA26-A-R5',  6, 'smpk', 'Alex Hebeish',           'Alex Hebeish',           'goal', null),
  ('COFTA26-A-R6',  1, 'ste',  'Julian Navanathan',      'Julian Navanathan',      'goal', null),
  ('COFTA26-B-R1',  1, 'bri',  'Martin Farkas',          'Martin Farkas',          'goal', null),
  ('COFTA26-B-R1',  2, 'cro',  'John Halaka',            'John Halaka',            'red_card', null),
  ('COFTA26-B-R2',  1, 'rot',  'Mitch Robinson',         'Mitch Robinson',         'goal', null),
  ('COFTA26-B-R2',  2, 'rot',  'Akon Aguek',             'Akon Aguek',             'goal', null),
  ('COFTA26-B-R3',  1, 'rot',  'Akon Aguek',             'Akon Aguek',             'goal', null),
  ('COFTA26-B-R6',  1, 'rot',  'Fnan',                   'Fnan',                   'goal', null),
  ('COFTA26-SF1',   1, 'bri',  'Steven Chotuis',         'Steven Chotuis',         'goal', null),
  ('COFTA26-SF1',   2, 'bri',  'Abanob Fakhoury',        'Abanob Fakhory',         'goal', null),
  ('COFTA26-SF1',   3, 'bri',  'Martin Farkas',          'Martin Farkas',          'goal', null),
  ('COFTA26-SF1',   4, 'bri',  'Petr Barkoci',           'Peter Barkoci',          'goal', null),
  ('COFTA26-SF1',   5, 'bri',  'Demas Ramsis',           'Demas Ramsis',           'goal', null),
  ('COFTA26-SF2',   1, 'rot',  'Steven Girgis',          'Steven Girgis',          'goal', null),
  ('COFTA26-SF2',   2, 'rot',  'Nathanial Glover',       'Nathanial Glover',       'goal', null),
  ('COFTA26-SF2',   3, 'rot',  'Mitch Robinson',         'Mitch Robinson',         'goal', null),
  ('COFTA26-SF2',   4, 'rot',  'Mark Girgis',            'Mark Girgis',            'goal', null),
  ('COFTA26-SF2',   5, 'rot',  'Faz Dad',                'Faz Dad',                'goal', null),
  ('COFTA26-FINAL', 1, 'bri',  'Abanob Fakhoury',        'Abanob Fakhory',         'goal', null),
  ('COFTA26-FINAL', 2, 'bri',  'Demas Ramsis',           'Demas Ramsis',           'yellow_card', null),
  ('COFTA26-FINAL', 3, 'bri',  'Alessio Saleh',          'Alessio Saleh',          'yellow_card', null),
  ('COFTA26-FINAL', 4, 'bri',  'Demas Ramsis',           'Demas Ramsis',           'goal', null),
  ('COFTA26-FINAL', 5, 'rot',  'Mark Girgis',            'Mark Girgis',            'goal', null)
) e(mid, seq, c, pn, pc, et, fl)
where not exists (select 1 from public.archive_match_events x where x.match_id like 'COFTA26-%');

-- ── awards: fifteen players of the match, and the three tournament awards ──
insert into public.archive_awards
  (edition_id, match_id, award_type, player_name, player_canonical, team_id, value,
   is_published_summary, flag)
select 'cofta-2026', mid, at, pn, pc, (select id from _c where code = c), null, false, fl
from (values
  ('COFTA26-A-R1',  'MOTM', 'Joe Howard',             'Joe Howard',             'gg',   null),
  ('COFTA26-A-R2',  'MOTM', 'Estifanous Woldemariam', 'Estifanous Woldemariam', 'km',   null),
  ('COFTA26-A-R3',  'MOTM', 'Jack Brennan',           'Jack Brennan',           'gg',   null),
  ('COFTA26-A-R4',  'MOTM', 'Julian Navanathan',      'Julian Navanathan',      'ste',  null),
  ('COFTA26-A-R5',  'MOTM', 'Jack Brennan',           'Jack Brennan',           'gg',   null),
  ('COFTA26-A-R6',  'MOTM', 'Julian Navanathan',      'Julian Navanathan',      'ste',  null),
  ('COFTA26-B-R1',  'MOTM', 'Seb Chotuis',            'Sebastian Chotuis',      'bri',  null),
  ('COFTA26-B-R2',  'MOTM', 'Mitch Robinson',         'Mitch Robinson',         'rot',  null),
  ('COFTA26-B-R3',  'MOTM', 'Akon Aguek',             'Akon Aguek',             'rot',  null),
  ('COFTA26-B-R4',  'MOTM', 'Pierre Mikhail',         'Pierre Mikhail',         'cro',  null),
  ('COFTA26-B-R5',  'MOTM', 'Shaddy Farid',           'Shaddy Farid',           'rot',  'named in a forfeited match'),
  ('COFTA26-B-R6',  'MOTM', 'Youssef Selim',          'Youssef Selim',          'rot',  null),
  ('COFTA26-SF1',   'MOTM', 'John Mikhail',           'John Mikhail',           'ste',  null),
  ('COFTA26-SF2',   'MOTM', 'Alex Wilcox',            'Alex Wilcox',            'rot',  null),
  ('COFTA26-FINAL', 'MOTM', 'Abraam Butrous',         'Abraam Butrous',         'bri',  null),
  (null, 'top_scorer',               'Demas Ramsis',   'Demas Ramsis',   'bri', 'shared golden boot; see D9'),
  (null, 'top_scorer',               'Mitch',          'Mitch Robinson', 'rot', 'shared golden boot; given as "Mitch"; see D9'),
  (null, 'golden_glove',             'Shaddy Farid',   'Shaddy Farid',   'rot', null),
  (null, 'player_of_the_tournament', 'Jack Brennan',   'Jack Brennan',   'gg',  null)
) a(mid, at, pn, pc, c, fl)
where not exists (select 1 from public.archive_awards x where x.edition_id = 'cofta-2026');

-- ── boards, derived from the events (the source publishes none) ─────────
insert into public.archive_leaderboards
  (edition_id, board_type, rank, player_name, player_canonical, team_id, value,
   value_source, is_canonical, flag)
select 'cofta-2026', bt, rk, pc, pc, (select id from _c where code = c), v,
       'derived_from_events', true, fl
from (values
  -- The two golden boot winners first among the eight tied on two. See the
  -- header: rank 1 is read as a trophy for a club with no award.
  ('goalscorer',  1, 'Demas Ramsis',      'bri',  2, 'tied on 2; shared golden boot'),
  ('goalscorer',  2, 'Mitch Robinson',    'rot',  2, 'tied on 2; shared golden boot'),
  ('goalscorer',  3, 'Abanob Fakhory',    'bri',  2, 'tied on 2'),
  ('goalscorer',  4, 'Akon Aguek',        'rot',  2, 'tied on 2'),
  ('goalscorer',  5, 'Daniel Samaan',     'gg',   2, 'tied on 2'),
  ('goalscorer',  6, 'Julian Navanathan', 'ste',  2, 'tied on 2'),
  ('goalscorer',  7, 'Mark Girgis',       'rot',  2, 'tied on 2'),
  ('goalscorer',  8, 'Martin Farkas',     'bri',  2, 'tied on 2'),
  ('goalscorer',  9, 'Alex Hebeish',      'smpk', 1, null),
  ('goalscorer', 10, 'Andrew Elnazir',    'gg',   1, null),
  ('goalscorer', 11, 'Faz Dad',           'rot',  1, null),
  ('goalscorer', 12, 'Fnan',              'rot',  1, null),
  ('goalscorer', 13, 'George Coutlakis',  'smpk', 1, null),
  ('goalscorer', 14, 'Jack Brennan',      'gg',   1, null),
  ('goalscorer', 15, 'Lueol Workneh',     'km',   1, null),
  ('goalscorer', 16, 'Natinael Genene',   'smpk', 1, null),
  ('goalscorer', 17, 'Nathanial Glover',  'rot',  1, null),
  ('goalscorer', 18, 'Nathaniel Ghebru',  'km',   1, null),
  ('goalscorer', 19, 'Pavly Makar',       'smpk', 1, null),
  ('goalscorer', 20, 'Peter Barkoci',     'bri',  1, null),
  ('goalscorer', 21, 'Steven Chotuis',    'bri',  1, null),
  ('goalscorer', 22, 'Steven Girgis',     'rot',  1, null),
  ('goalscorer', 23, 'Yoel Samuel',       'km',   1, null),
  ('goalscorer', 24, 'Youssif Zaki',      'smpk', 1, null),
  ('man_of_the_match',  1, 'Jack Brennan',           'gg',   2, null),
  ('man_of_the_match',  2, 'Julian Navanathan',      'ste',  2, null),
  ('man_of_the_match',  3, 'Abraam Butrous',         'bri',  1, null),
  ('man_of_the_match',  4, 'Akon Aguek',             'rot',  1, null),
  ('man_of_the_match',  5, 'Alex Wilcox',            'rot',  1, null),
  ('man_of_the_match',  6, 'Estifanous Woldemariam', 'km',   1, null),
  ('man_of_the_match',  7, 'Joe Howard',             'gg',   1, null),
  ('man_of_the_match',  8, 'John Mikhail',           'ste',  1, null),
  ('man_of_the_match',  9, 'Mitch Robinson',         'rot',  1, null),
  ('man_of_the_match', 10, 'Pierre Mikhail',         'cro',  1, null),
  ('man_of_the_match', 11, 'Sebastian Chotuis',      'bri',  1, null),
  ('man_of_the_match', 12, 'Shaddy Farid',           'rot',  1, null),
  ('man_of_the_match', 13, 'Youssef Selim',          'rot',  1, null)
) b(bt, rk, pc, c, v, fl)
where not exists (select 1 from public.archive_leaderboards x where x.edition_id = 'cofta-2026');

-- ── player registry ─────────────────────────────────────────────────────
-- The four new source spellings join their existing players...
update public.archive_players p
   set variants = array(select distinct unnest(p.variants || array[v.variant]))
  from (values ('Sebastian Chotuis', 'Seb Chotuis'),
               ('Peter Barkoci',     'Petr Barkoci'),
               ('Abanob Fakhory',    'Abanob Fakhoury'),
               ('Natinael Genene',   'Natina''el Genene')) v(canonical, variant)
 where p.canonical_name = v.canonical;

-- ...and everyone the registry has never seen gets a row. Ids use the same
-- documented shape as the team scheme, uuidv5(DNS, 'archive_player:' || name):
-- the namespace behind 0021's original player ids is not recoverable either.
insert into public.archive_players (id, canonical_name, variants, confidence, rationale)
select extensions.uuid_generate_v5(extensions.uuid_ns_dns(), 'archive_player:' || n.name),
       n.name, array[n.name]::text[], null, null
from (
  select distinct player_canonical as name from public.archive_match_events
   where match_id like 'COFTA26-%' and player_canonical is not null
  union
  select distinct player_canonical from public.archive_awards
   where edition_id = 'cofta-2026' and player_canonical is not null
) n
where not exists (select 1 from public.archive_players p where p.canonical_name = n.name);

-- ── the conflict it raises ──────────────────────────────────────────────
insert into public.archive_conflicts (id, scope, severity, issue, detail, resolution, status)
values ('D9', 'cofta-2026', 'low',
  'The shared golden boot does not follow from the event record.',
  'Adam confirms the golden boot was shared by Demas Ramsis (Brighton) and ''Mitch'' - Mitch Robinson (Rotherham), the only Mitch in the 2026 record. The tourneyhub events give both of them two goals, but six others also have two: Abanob Fakhory, Akon Aguek, Daniel Samaan, Julian Navanathan, Mark Girgis and Martin Farkas. One St George goal has no scorer displayed. The tie-break the organisers used, if any, is not recorded.',
  'The awards are the organiser''s and stand as awards. The goalscorer board is derived from the events and keeps all eight on two, listing the two winners first so the board-stands-in-for-trophy rule cannot hand a golden boot to a third club. UNRESOLVED as to the tie-break; non-blocking.',
  'open')
on conflict (id) do nothing;

-- ── checks ──────────────────────────────────────────────────────────────
do $do$
declare n int; x int; y int;
begin
  -- seven clubs, each resolved to exactly one A-team row
  select count(*) into n from _c;
  if n <> 7 then raise exception 'expected 7 clubs resolved, found %', n; end if;
  select count(*) into n from public.archive_edition_teams where edition_id = 'cofta-2026';
  if n <> 7 then raise exception 'expected 7 entrants, found %', n; end if;
  select count(*) into n from public.archive_edition_teams et
    join public.archive_teams t on t.id = et.team_id
   where et.edition_id = 'cofta-2026' and t.parent_club is not null;
  if n <> 0 then raise exception 'a B team was entered into COFTA 2026'; end if;

  -- Kidane Mihret is its own club and Hove is untouched
  if (select city from public.archive_teams where live_team_id = 'km') is distinct from 'Willesden' then
    raise exception 'Kidane Mihret registry row missing or wrong';
  end if;
  if exists (select 1 from public.archive_edition_teams et join public.archive_teams t on t.id = et.team_id
              where et.edition_id = 'cofta-2026' and t.city = 'Hove') then
    raise exception 'Hove was entered into COFTA 2026; Kidane Mihret took that slot';
  end if;

  select count(*) into n from public.archive_matches where edition_id = 'cofta-2026';
  if n <> 15 then raise exception 'expected 15 matches, found %', n; end if;
  select count(*) into n from public.archive_matches
   where edition_id = 'cofta-2026' and (home_team_id is null or away_team_id is null);
  if n <> 0 then raise exception '% match(es) lost a team', n; end if;

  -- EVERY SCORE IS ACCOUNTED FOR: goal events per side equal the score, except
  -- the forfeit, which has none by design.
  select count(*) into n from public.archive_matches m
   where m.edition_id = 'cofta-2026' and m.decided_by is distinct from 'forfeit'
     and (m.home_score <> (select count(*) from public.archive_match_events e
                            where e.match_id = m.id and e.event_type = 'goal' and e.team_id = m.home_team_id)
       or m.away_score <> (select count(*) from public.archive_match_events e
                            where e.match_id = m.id and e.event_type = 'goal' and e.team_id = m.away_team_id));
  if n <> 0 then raise exception '% match(es) where the goals do not add up to the score', n; end if;
  if exists (select 1 from public.archive_match_events where match_id = 'COFTA26-B-R5' and event_type = 'goal') then
    raise exception 'the forfeit must carry no goals';
  end if;

  select count(*) into n from public.archive_match_events where match_id like 'COFTA26-%';
  if n <> 37 then raise exception 'expected 37 events, found %', n; end if;
  select count(*) into n from public.archive_match_events
   where match_id like 'COFTA26-%' and event_type = 'goal' and player_name is null;
  if n <> 1 then raise exception 'expected exactly 1 goal with no scorer, found %', n; end if;

  -- the standings agree with the matches: points, and derived GF/GA against GD
  select count(*) into n from public.archive_standings s
   where s.group_id like 'cofta-2026::%'
     and (s.gf_derived - s.ga_derived <> s.gd or s.w * 3 + s.d <> s.pts or s.w + s.d + s.l <> s.p);
  if n <> 0 then raise exception '% standings row(s) do not reconcile', n; end if;
  select sum(gf_derived), sum(ga_derived) into x, y from public.archive_standings
   where group_id like 'cofta-2026::%';
  if x <> y then raise exception 'group GF % and GA % differ', x, y; end if;
  select sum(home_score + away_score) into n from public.archive_matches
   where edition_id = 'cofta-2026' and stage = 'group';
  if n <> x then raise exception 'group-stage goals % do not match standings GF %', n, x; end if;

  -- one player of the match per match
  select count(*) into n from public.archive_awards
   where edition_id = 'cofta-2026' and award_type = 'MOTM';
  if n <> 15 then raise exception 'expected 15 players of the match, found %', n; end if;

  -- the champion, the awards, and where they land
  if (select t.city from public.archive_editions e join public.archive_teams t on t.id = e.champion_team_id
       where e.id = 'cofta-2026') <> 'Brighton' then
    raise exception 'champion is not Brighton';
  end if;
  select count(*) into n from public.archive_awards
   where edition_id = 'cofta-2026' and match_id is null and award_type = 'top_scorer'
     and player_canonical in ('Demas Ramsis', 'Mitch Robinson');
  if n <> 2 then raise exception 'the shared golden boot should be 2 rows, found %', n; end if;
  if (select player_canonical from public.archive_awards
       where edition_id = 'cofta-2026' and award_type = 'golden_glove') is distinct from 'Shaddy Farid' then
    raise exception 'golden glove missing';
  end if;
  if (select t.city from public.archive_awards a join public.archive_teams t on t.id = a.team_id
       where a.edition_id = 'cofta-2026' and a.award_type = 'player_of_the_tournament') <> 'Golders Green' then
    raise exception 'player of the tournament not recorded against Golders Green';
  end if;

  -- NO THIRD GOLDEN BOOT: rank 1 on the board is one of the two winners
  if (select player_canonical from public.archive_leaderboards
       where edition_id = 'cofta-2026' and board_type = 'goalscorer' and rank = 1)
     not in ('Demas Ramsis', 'Mitch Robinson') then
    raise exception 'goalscorer rank 1 is not a golden boot winner';
  end if;
  select sum(value) into n from public.archive_leaderboards
   where edition_id = 'cofta-2026' and board_type = 'goalscorer';
  if n <> 32 then raise exception 'goalscorer board totals %, the named goals total 32', n; end if;

  -- ONE SPELLING FOR ONE MAN, still
  select count(distinct player_canonical) into n from public.archive_match_events
   where player_canonical ilike 'Demas%';
  if n <> 1 then raise exception 'Demas has forked into % spellings', n; end if;
  if exists (select 1 from public.archive_match_events where match_id like 'COFTA26-%'
              and player_canonical in ('Seb Chotuis', 'Petr Barkoci', 'Abanob Fakhoury', 'Natina''el Genene')) then
    raise exception 'a source spelling was stored as a canonical identity';
  end if;
  -- held back, not merged
  if exists (select 1 from public.archive_match_events where player_name = 'Faz Dad'
              and player_canonical <> 'Faz Dad') then
    raise exception 'Faz Dad was merged; Q14 has not been answered';
  end if;
  -- two Chotuis brothers stay two people
  if not exists (select 1 from public.archive_match_events where match_id = 'COFTA26-SF1'
                  and player_name = 'Steven Chotuis' and player_canonical = 'Steven Chotuis')
     or not exists (select 1 from public.archive_awards where match_id = 'COFTA26-B-R1'
                     and player_name = 'Seb Chotuis' and player_canonical = 'Sebastian Chotuis') then
    raise exception 'Steven and Sebastian Chotuis have been confused';
  end if;

  -- every 2026 canonical name is in the registry
  select count(*) into n from (
    select player_canonical c from public.archive_match_events where match_id like 'COFTA26-%'
    union select player_canonical from public.archive_awards where edition_id = 'cofta-2026'
  ) q left join public.archive_players p on p.canonical_name = q.c
   where q.c is not null and p.id is null;
  if n <> 0 then raise exception '% 2026 name(s) missing from the registry', n; end if;
end
$do$;

drop table _c;

commit;
