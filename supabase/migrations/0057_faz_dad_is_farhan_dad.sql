-- 0057 — two answers from Adam on the COFTA 2026 import, 14 September.
--
-- 1. "FAZ DAD" IS FARHAN DAD (Q14). The Rotherham semi-final scorer and the
--    Nottingham player from CONAFA 2026 are one man. 0056 held the merge back,
--    deliberately, because a nickname across two clubs is the Q11 pattern; it
--    waited for his word and now has it.
--    `player_name` keeps "Faz Dad" — it is what the tourneyhub page printed.
--    Only the identity moves: the event's canonical, the derived board row
--    (which renders the canonical name), and the registry, where "Faz Dad"
--    becomes a variant of Farhan Dad and its own row is removed.
--    Farhan Dad now appears for two clubs, which the Players list on each club
--    page already handles: it groups by club, then by canonical name.
--    The board rank does not move: "Farhan Dad" still sorts between Andrew
--    Elnazir and Fnan among the one-goal scorers.
--
-- 2. NO TIE-BREAK WAS USED FOR THE GOLDEN BOOT (D9). Recorded on the
--    conflict and the conflict closed. The awards and the event record still
--    disagree — eight players on two goals, two golden boots — and that is
--    kept rather than reconciled: with no tie-break, either the events are
--    incomplete or the award rested on something they do not show, and the
--    archive cannot tell which. Nothing about the awards or the board changes.
--
-- ARCHIVE_V moves to v19.

begin;

update public.archive_match_events
   set player_canonical = 'Farhan Dad'
 where match_id = 'COFTA26-SF2' and player_name = 'Faz Dad';

update public.archive_leaderboards
   set player_name = 'Farhan Dad', player_canonical = 'Farhan Dad'
 where edition_id = 'cofta-2026' and board_type = 'goalscorer' and player_canonical = 'Faz Dad';

update public.archive_players
   set variants = array(select distinct unnest(variants || array['Faz Dad'])),
       confidence = 'confirmed',
       rationale = 'Organiser-confirmed 14 September 2026 (Q14): Faz Dad (Rotherham, COFTA 2026) is Farhan Dad (Nottingham, CONAFA 2026).'
 where canonical_name = 'Farhan Dad';

delete from public.archive_players where canonical_name = 'Faz Dad';

update public.archive_conflicts
   set detail = detail || ' Adam confirms, 14 September 2026, that NO tie-break was used.',
       resolution = 'The awards are the organiser''s and stand as awards: canonical authority. The discrepancy with the event record is kept, not reconciled - no tie-break explains it, so either the tourneyhub events are incomplete or the award was decided on something they do not show, and the archive cannot tell which. The goalscorer board is derived from the events and keeps all eight on two, listing the two winners first so the board-stands-in-for-trophy rule cannot hand a golden boot to a third club. RESOLVED as far as the archive can take it; do not ''fix'' the board or the awards to agree with each other.',
       status = 'resolved'
 where id = 'D9' and status = 'open';

do $do$
declare n int;
begin
  -- no identity called Faz Dad survives anywhere
  select count(*) into n from (
    select player_canonical c from public.archive_match_events
    union all select player_canonical from public.archive_leaderboards
    union all select player_canonical from public.archive_awards
    union all select canonical_name from public.archive_players) q
   where q.c = 'Faz Dad';
  if n <> 0 then raise exception '% row(s) still treat Faz Dad as his own identity', n; end if;

  -- the source's string is kept where it was printed
  if not exists (select 1 from public.archive_match_events
                  where match_id = 'COFTA26-SF2' and player_name = 'Faz Dad'
                    and player_canonical = 'Farhan Dad') then
    raise exception 'the semi-final goal lost its source spelling or was not re-keyed';
  end if;

  -- one man, two editions, two clubs
  select count(distinct m.edition_id) into n
    from public.archive_match_events e join public.archive_matches m on m.id = e.match_id
   where e.player_canonical = 'Farhan Dad';
  if n <> 2 then raise exception 'Farhan Dad should score in 2 editions, found %', n; end if;
  if not exists (select 1 from public.archive_players
                  where canonical_name = 'Farhan Dad' and 'Faz Dad' = any(variants)) then
    raise exception 'Faz Dad is not recorded as a variant of Farhan Dad';
  end if;

  -- nothing else about the edition moved
  select sum(value) into n from public.archive_leaderboards
   where edition_id = 'cofta-2026' and board_type = 'goalscorer';
  if n <> 32 then raise exception 'goalscorer board totals %, expected 32', n; end if;
  if (select player_canonical from public.archive_leaderboards
       where edition_id = 'cofta-2026' and board_type = 'goalscorer' and rank = 1)
     not in ('Demas Ramsis', 'Mitch Robinson') then
    raise exception 'goalscorer rank 1 is no longer a golden boot winner';
  end if;
  select count(*) into n from public.archive_awards
   where edition_id = 'cofta-2026' and award_type = 'top_scorer';
  if n <> 2 then raise exception 'the shared golden boot should still be 2 rows, found %', n; end if;

  if (select status from public.archive_conflicts where id = 'D9') <> 'resolved' then
    raise exception 'D9 not closed';
  end if;
end
$do$;

commit;
