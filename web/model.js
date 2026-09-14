/**
 * COFTA 2026 — clock maths and standings.
 *
 * Nothing here ticks and nothing here writes. Every phone derives the minute
 * locally from the anchor timestamp on the match row, which is why polling
 * every few seconds still gives a clock that never lags.
 */

/**
 * HALF LENGTH IS NOT ONE NUMBER. The 2026 rules give Group B shorter halves
 * than everything else:
 *
 *   Group A            20 minutes   3 games  = 120 minutes
 *   Group B            15 minutes   4 games  = 120 minutes
 *   Semi-finals, final 20 minutes
 *
 * The two group formats are deliberately balanced to the same 120 minutes of
 * football on the Saturday, which is the whole reason Group B is shorter —
 * three clubs playing each other twice would otherwise play more football than
 * four clubs playing each other once. It is a rule, not a rounding.
 *
 * `HALF_MIN`/`HALF_MS` remain the default for everything that is not Group B.
 * ANYTHING THAT HAS A MATCH IN HAND SHOULD USE `halfMsFor(m)` INSTEAD: the
 * minute label, added time, and the half length handed to `set_clock`, which
 * banks it as the second half's starting total. A Group B second half started
 * with 20 minutes would jump the clock straight to 20:00.
 */
export const HALF_MIN = 20;
export const HALF_MS = HALF_MIN * 60 * 1000;
export const HALF_MIN_B = 15;
export const halfMinFor = (m) => (m && m.stage === 'B' ? HALF_MIN_B : HALF_MIN);
export const halfMsFor = (m) => halfMinFor(m) * 60 * 1000;

/* ── server time offset ──────────────────────────────────── */
let offset = 0;
/** The snapshot carries the server's `now`, so every poll re-corrects any
 *  drift between this device's clock and the database's. Free of charge. */
export function syncFromSnapshot(serverNowIso, requestSentAt) {
  const rtt = Date.now() - requestSentAt;
  offset = Date.parse(serverNowIso) + rtt / 2 - Date.now();
}
export const now = () => Date.now() + offset;
export const getOffset = () => offset;

/* ── clock ───────────────────────────────────────────────── */
export function elapsedMs(m) {
  if (!m.run || !m.anchor) return Number(m.accum || 0);
  return Number(m.accum || 0) + Math.max(0, now() - Date.parse(m.anchor));
}

export function minuteLabel(m) {
  const e = elapsedMs(m);
  // Per match, not per tournament — a Group B game reads 15+2, not 20+2.
  const hms = halfMsFor(m), hmin = halfMinFor(m);
  if (m.status === 'first_half' && e > hms)
    return `${hmin}+${Math.floor((e - hms) / 60000) + 1}`;
  if (m.status === 'second_half' && e > 2 * hms)
    return `${hmin * 2}+${Math.floor((e - 2 * hms) / 60000) + 1}`;
  return String(Math.floor(e / 60000) + 1);
}

export function mmss(ms) {
  const t = Math.max(0, Math.floor(ms / 1000));
  return `${String(Math.floor(t / 60)).padStart(2, '0')}:${String(t % 60).padStart(2, '0')}`;
}

export const isLive = (m) => m.status === 'first_half' || m.status === 'second_half';
export const hasStarted = (m) => m.status !== 'scheduled';
export const isKnockout = (m) => m.stage !== 'A' && m.stage !== 'B';
/** A level knockout tie that has not yet been settled on penalties.
 *  `!m.pd` matters: without it the shootout panel would reappear after the
 *  result was confirmed, inviting someone to enter it twice. */
export const needsShootout = (m) =>
  isKnockout(m) && m.status === 'full_time' && m.hs === m.as && !m.ff && !m.pd;

/** What the badge on a fixture row should read. */
export function statusLabel(m) {
  if (m.ff) return 'Forfeit';
  switch (m.status) {
    case 'scheduled':  return m.kickoff;
    case 'half_time':  return 'Half time';
    case 'full_time':
      if (m.pd) return `${m.ph}\u2013${m.pa} on pens`;
      return needsShootout(m) ? 'Shootout pending' : 'Full time';
    default:
      return `${minuteLabel(m)}\u2032${m.run ? '' : ' stopped'}`;
  }
}

export function stageLabel(m) {
  return { A: 'Group A', B: 'Group B', SF1: 'Semi-final 1',
           SF2: 'Semi-final 2', FINAL: 'Final' }[m.stage] ?? m.stage;
}

/** Winner of a tie, or null if it is not settled. */
export function winnerOf(m) {
  if (!m) return null;
  if (m.ff) return m.ff === 'home' ? m.away : m.home;   // the OTHER side wins
  if (m.status !== 'full_time') return null;
  if (m.hs > m.as) return m.home;
  if (m.as > m.hs) return m.away;
  if (m.pd) return m.ph > m.pa ? m.home : m.away;
  return null;
}

/* ── standings, computed never stored ────────────────────── */
/**
 * COFTA rules, tie-breaks in order:
 *   1. points
 *   2. head-to-head between the tied clubs
 *   3. goal difference
 *   4. goals scored
 *   5. a one-off penalty shoot-out
 *
 * Head-to-head first is unusual and it is what makes this fiddly: it cannot
 * be a simple comparator, because with three clubs level the comparison is
 * not transitive. The standard resolution, and the one used here, is a
 * mini-league among only the tied clubs, using only the matches they played
 * against each other.
 *
 * Anything the rules cannot separate is flagged `unresolved`, because the
 * answer is then a penalty shoot-out arranged off the pitch — not something
 * the app should invent.
 */

function blankRow(t) {
  return { team: t, p: 0, w: 0, d: 0, l: 0, f: 0, a: 0, pts: 0, gd: 0, unresolved: false };
}

function tallyInto(rows, matches) {
  const by = Object.fromEntries(rows.map(r => [r.team.id, r]));
  for (const m of matches) {
    if (!m.home || !m.away || !hasStarted(m)) continue;
    const H = by[m.home], A = by[m.away];
    if (!H || !A) continue;
    H.p++; A.p++;
    H.f += m.hs; H.a += m.as; A.f += m.as; A.a += m.hs;
    if (m.hs > m.as) { H.w++; A.l++; }
    else if (m.as > m.hs) { A.w++; H.l++; }
    else { H.d++; A.d++; }
  }
  for (const r of rows) { r.pts = r.w * 3 + r.d; r.gd = r.f - r.a; }
  return rows;
}

/** The stored one-off shoot-out for a pair, if it has been played. */
function tieResult(ties, x, y) {
  const [lo, hi] = x < y ? [x, y] : [y, x];
  const t = (ties || []).find(t => t.a === lo && t.b === hi);
  if (!t) return null;
  return { ...t, winner: t.sa > t.sb ? t.a : t.b };
}

/** Mini-league among the tied clubs, counting only matches between them. */
function headToHead(tied, matches) {
  const ids = new Set(tied.map(r => r.team.id));
  const sub = matches.filter(m => ids.has(m.home) && ids.has(m.away));
  const mini = tallyInto(tied.map(r => blankRow(r.team)), sub);
  return Object.fromEntries(mini.map(r => [r.team.id, r]));
}

/** Order a group of clubs already level on points. */
function breakTie(tied, matches, ties) {
  if (tied.length === 1) return tied;

  const h2h = headToHead(tied, matches);
  const played = tied.every(r => h2h[r.team.id].p > 0);

  const sorted = [...tied].sort((x, y) => {
    if (played) {
      const a = h2h[x.team.id], b = h2h[y.team.id];
      if (b.pts !== a.pts) return b.pts - a.pts;   // head-to-head points
      if (b.gd  !== a.gd)  return b.gd  - a.gd;    // head-to-head goal difference
      if (b.f   !== a.f)   return b.f   - a.f;     // head-to-head goals scored
    }
    if (y.gd !== x.gd) return y.gd - x.gd;         // overall goal difference
    if (y.f  !== x.f)  return y.f  - x.f;          // overall goals scored
    return 0;
  });

  // Anything still level after all four steps needs a one-off shoot-out.
  // If that shoot-out has been played, it is the fifth and final tie-break:
  // the winner ranks above the loser and the pair is settled, not flagged.
  for (let i = 0; i < sorted.length - 1; i++) {
    const a = sorted[i], b = sorted[i + 1];
    const ha = h2h[a.team.id], hb = h2h[b.team.id];
    const sameH2H = !played || (ha.pts === hb.pts && ha.gd === hb.gd && ha.f === hb.f);
    if (!(sameH2H && a.gd === b.gd && a.f === b.f)) continue;

    const t = tieResult(ties, a.team.id, b.team.id);
    if (t) {
      if (t.winner === b.team.id) { sorted[i] = b; sorted[i + 1] = a; }
      sorted[i].tie = 'W'; sorted[i + 1].tie = 'L';
    } else {
      a.unresolved = true; b.unresolved = true;
    }
  }
  return sorted;
}

export function standings(teams, matches, group, ties = []) {
  const rows = tallyInto(
    teams.filter(t => t.group_letter === group).map(blankRow),
    matches);

  // group by points, break each tie, then flatten
  const byPts = new Map();
  for (const r of rows) {
    if (!byPts.has(r.pts)) byPts.set(r.pts, []);
    byPts.get(r.pts).push(r);
  }
  const out = [];
  for (const pts of [...byPts.keys()].sort((a, b) => b - a)) {
    const bucket = byPts.get(pts);
    // clubs that have played nothing yet just sort by name, not by tie-break
    const settled = bucket.some(r => r.p > 0)
      ? breakTie(bucket, matches, ties)
      : bucket.sort((x, y) => x.team.city.localeCompare(y.team.city));
    out.push(...settled);
  }
  return out;
}

/* ── leaderboards ────────────────────────────────────────── */
/**
 * Standard competition ranking, the "1224" kind: rows level on the ranked
 * number share the higher place, and the places they consume are then
 * skipped — two joint seconds are followed by a fourth, never a third.
 * Dense ranking (1,2,2,3) would quietly promote whoever came next, which is
 * not what a trophy board means by "joint second".
 *
 * `scoreOf` pulls the number being ranked. The golden glove ranks upward —
 * fewest conceded wins — so `lowerIsBetter` flips the comparison rather than
 * keeping a second copy of this. `tieBreak` only orders rows that already
 * share a place; it never changes the place itself.
 *
 * Returns [{ item, score, place, joint }] in display order.
 */
export function rankRows(items, scoreOf, { lowerIsBetter = false, tieBreak } = {}) {
  const sorted = [...(items || [])].sort((a, b) => {
    const d = lowerIsBetter ? scoreOf(a) - scoreOf(b) : scoreOf(b) - scoreOf(a);
    if (d) return d;
    return tieBreak ? tieBreak(a, b) : 0;
  });

  const out = [];
  let place = 0, prev = 0, started = false;
  sorted.forEach((item, i) => {
    const score = scoreOf(item);
    if (!started || score !== prev) { place = i + 1; prev = score; started = true; }
    out.push({ item, score, place });
  });

  const held = {};
  for (const r of out) held[r.place] = (held[r.place] || 0) + 1;
  for (const r of out) r.joint = held[r.place] > 1;
  return out;
}

/**
 * Count one kind of event per player, ranked. Players with none are absent
 * — a leaderboard of nobodies on nought helps no one.
 *
 * `keyOf` says which player the row belongs to. That is the event's own
 * player for everything except assists, which credit `e.a` instead.
 */
function playerBoard(events, pred, players, keyOf = (e) => e.p) {
  const tally = {};
  for (const e of (events || [])) {
    const id = keyOf(e);
    if (e.voided || !id || !pred(e)) continue;
    tally[id] = (tally[id] || 0) + 1;
  }
  const rows = Object.entries(tally).map(([id, n]) => ({
    id, n,
    name: players?.[id]?.name ?? id,
    team: players?.[id]?.team ?? null,
  }));
  return rankRows(rows, r => r.n, { tieBreak: (a, b) => a.name.localeCompare(b.name) });
}

/** Every player with at least one attributed goal. */
export const goldenBootBoard = (events, players = {}) =>
  playerBoard(events, e => e.t === 'goal', players);

/**
 * Every player credited with at least one assist.
 *
 * An assist only ever hangs off a goal — the database enforces that, and
 * refuses to let a scorer assist themselves — so this counts goals by the
 * player named in the assist field, not the one who scored.
 */
export const assistsBoard = (events, players = {}) =>
  playerBoard(events, e => e.t === 'goal' && e.a, players, e => e.a);

/** Every player with at least one man-of-the-match award. */
export const playerOfTournamentBoard = (events, players = {}) =>
  playerBoard(events, e => e.t === 'motm', players);

/** Goals conceded per club — the golden glove board is club-level even though
 *  the trophy itself goes to a goalkeeper. Fewest conceded ranks first. */
export function goldenGloveBoard(teams, matches) {
  const conceded = {};
  for (const t of (teams || [])) conceded[t.id] = { team: t, played: 0, against: 0 };
  for (const m of (matches || [])) {
    if (!m.home || !m.away || !hasStarted(m)) continue;
    const H = conceded[m.home], A = conceded[m.away];
    if (!H || !A) continue;
    H.played++; H.against += m.as;
    A.played++; A.against += m.hs;
  }
  return rankRows(Object.values(conceded).filter(c => c.played > 0), r => r.against, {
    lowerIsBetter: true,
    tieBreak: (a, b) => a.team.city.localeCompare(b.team.city),
  });
}

/* ── who leads a board, and what a tie at the top means ──── */
/**
 * Everyone in first place on any of the three boards — one row normally, more
 * when the top is joint. Board rows already carry their place, so this is the
 * one place that decides what "leading" means, rather than each card deciding
 * again with its own filter.
 */
/** Every player with at least one attributed yellow. Cards logged without a
 *  name still count on the match report; they cannot appear on a board. */
export const yellowCardBoard = (events, players = {}) =>
  playerBoard(events, e => e.t === 'yellow', players);

/** Every player sent off. Usually empty, which is the good outcome. */
export const redCardBoard = (events, players = {}) =>
  playerBoard(events, e => e.t === 'red', players);

/**
 * Per-club match tallies, the base for the team boards.
 *
 * `played`, `for` and `against` follow the same rule the golden glove has
 * always used, so scored and conceded always agree with each other. A clean
 * sheet is stricter on purpose: it needs a match actually played out to full
 * time and not forfeited, because a 3–0 awarded at a desk is a result and
 * not a goalkeeping performance.
 */
function teamTally(teams, matches) {
  const by = {};
  for (const t of (teams || [])) by[t.id] = { team: t, played: 0, for: 0, against: 0, clean: 0 };
  for (const m of (matches || [])) {
    if (!m.home || !m.away || !hasStarted(m)) continue;
    const H = by[m.home], A = by[m.away];
    if (!H || !A) continue;
    H.played++; A.played++;
    H.for += m.hs; H.against += m.as;
    A.for += m.as; A.against += m.hs;
    if (m.status === 'full_time' && !m.ff) {
      if (m.as === 0) H.clean++;
      if (m.hs === 0) A.clean++;
    }
  }
  return Object.values(by).filter(r => r.played > 0);
}

const byCity = (a, b) => a.team.city.localeCompare(b.team.city);

/** Goals scored, most first. */
export const goalsScoredBoard = (teams, matches) =>
  rankRows(teamTally(teams, matches), r => r.for, { tieBreak: byCity });

/** Goals conceded, fewest first — the golden glove board under its plain
 *  name. One implementation, so the trophy and the stat can never disagree. */
export const goalsConcededBoard = goldenGloveBoard;

/** Clean sheets, most first. */
export const cleanSheetsBoard = (teams, matches) =>
  rankRows(teamTally(teams, matches), r => r.clean, { tieBreak: byCity });

/**
 * How many different players have scored for each club — a squad that shares
 * its goals around against one that relies on a single striker.
 *
 * Counts distinct players with at least one attributed goal. Own goals are
 * excluded: they are credited to the other side's score and belong to nobody
 * as a scorer. A goal logged without a name cannot count either, since there
 * is no player to be distinct from.
 */
export function distinctScorersBoard(teams, events, players = {}) {
  const sets = {};
  for (const t of (teams || [])) sets[t.id] = new Set();
  for (const e of (events || [])) {
    if (e.voided || e.t !== 'goal' || !e.p) continue;
    const team = players?.[e.p]?.team;
    if (team && sets[team]) sets[team].add(e.p);
  }
  const rows = (teams || [])
    .map(t => ({ team: t, n: sets[t.id].size }))
    .filter(r => r.n > 0);
  return rankRows(rows, r => r.n, { tieBreak: byCity });
}

/**
 * The first n rows of a ranked board, for a preview card.
 *
 * ROWS, not places. If four players tie for first, a three-row preview shows
 * three of them and the full board tells the rest — the alternative, showing
 * every row that shares a place, makes the card's height depend on how level
 * the tournament happens to be. The order is whatever rankRows settled, so it
 * is deterministic and the preview always matches the top of the board it
 * previews, tie-break and all.
 */
export const topRows = (board, n = 3) => (board || []).slice(0, n);

export const leaders = (board) => (board || []).filter(r => r.place === 1);

/**
 * The golden glove is the trophy the app cannot award on its own:
 * "Where there is a tie, it will be decided by the church managers."
 *
 * The other two duplicate instead — a shared golden boot means a second
 * trophy is bought — so only this one turns a joint lead into a decision
 * taken off the app. The organiser's trophy panel deliberately starts the
 * glove with nobody picked for exactly this reason.
 */
export const decidedByManagers = (gloveBoard) => leaders(gloveBoard).length > 1;

/* ── trophies ────────────────────────────────────────────── */
/** The three trophies, in the order they are presented. All go to players —
 *  the golden glove to a goalkeeper, even though its board is club-level. */
export const TROPHIES = [
  ['golden_boot',          'Golden Boot'],
  ['player_of_tournament', 'Player of the Tournament'],
  ['golden_glove',         'Golden Glove'],
];

export const trophyLabel = (key) =>
  (TROPHIES.find(([k]) => k === key) ?? [, key])[1];

/** Nothing is presented until the final is over, one way or the other. */
export function finalComplete(matches) {
  const f = (matches || []).find(m => m.stage === 'FINAL');
  return !!f && (f.status === 'full_time' || !!f.ff);
}

/**
 * Confirmed winners from a snapshot, as { trophy: [playerId, ...] }.
 * Deliberately tolerant: a snapshot cached by an older build has no
 * `trophies` key at all, and that must read as "none confirmed yet" rather
 * than throwing on a phone that has not reloaded since the deploy.
 */
export function confirmedTrophies(snap) {
  const raw = snap?.trophies;
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return {};
  const out = {};
  for (const [key] of TROPHIES) {
    const ids = raw[key];
    if (Array.isArray(ids) && ids.length) out[key] = ids.filter(Boolean);
  }
  return out;
}

/** What a player's profile should list under Honours. */
export function honoursFor(playerId, trophies) {
  if (!playerId) return [];
  return TROPHIES
    .filter(([k]) => (trophies?.[k] || []).includes(playerId))
    .map(([k, label]) => ({
      key: k, label,
      shared: (trophies[k] || []).length > 1,
    }));
}

/* ── suspensions ─────────────────────────────────────────── */
/**
 * COFTA discipline:
 *   - two yellows in SEPARATE matches  -> miss the next match
 *   - one red                          -> miss the next match
 *   - a yellow in the group stage and a yellow in the semi-final do NOT
 *     combine, so yellows are counted per phase, not across the tournament
 *
 * A ban applies to the player's OWN CLUB's next fixture, not simply the next
 * match in the timetable — those are rarely the same thing when two pitches
 * are running.
 *
 * Needs player attribution on card events. Without it cards are still
 * recorded, but nobody can be suspended.
 */
export function suspensions(matches, events, players = {}) {
  const chrono = [...matches]
    .filter(hasStarted)
    .sort((a, b) => a.day - b.day || a.kickoff.localeCompare(b.kickoff));

  // every match a club is involved in, in order — including ones not yet played
  const fixturesFor = (teamId) => [...matches]
    .filter(m => m.home === teamId || m.away === teamId)
    .sort((a, b) => a.day - b.day || a.kickoff.localeCompare(b.kickoff));

  const phaseOf = (m) => (isKnockout(m) ? 'knockout' : 'group');
  const out = {};
  const yellows = {};

  for (const m of chrono) {
    const phase = phaseOf(m);
    for (const e of events.filter(x => x.m === m.id && !x.voided)) {
      if (!e.p) continue;                       // no player attributed
      const teamId = players[e.p]?.team
        ?? (e.s === 'home' ? m.home : e.s === 'away' ? m.away : null);

      const ban = (reason) => {
        if (out[e.p]) return;                   // already banned, do not stack
        const fx = fixturesFor(teamId);
        const here = fx.findIndex(x => x.id === m.id);
        out[e.p] = {
          player: players[e.p]?.name ?? e.p,
          team: teamId,
          reason,
          misses: here >= 0 ? (fx[here + 1] ?? null) : null,
        };
      };

      if (e.t === 'red') ban('Red card');

      if (e.t === 'yellow') {
        yellows[e.p] ??= { group: new Set(), knockout: new Set() };
        yellows[e.p][phase].add(m.id);
        if (yellows[e.p][phase].size >= 2) ban('Two yellow cards');
      }
    }
  }
  return out;
}

/** Players unavailable for one specific match. */
export function suspendedFor(matchId, matches, events, players = {}) {
  return Object.entries(suspensions(matches, events, players))
    .filter(([, s]) => s.misses?.id === matchId)
    .map(([id, s]) => ({ id, ...s }));
}

/* ── knockout slots ──────────────────────────────────────── */
/** Every match in the group finished, whether played or forfeited. */
function groupComplete(matches, g) {
  const ms = matches.filter(m => m.stage === g);
  return ms.length > 0 && ms.every(m => m.status === 'full_time' || !!m.ff);
}

/**
 * The matches keeping a group open once its table already LOOKS finished.
 *
 * THE TABLE COUNTS A MATCH FROM KICK-OFF, NOT FROM FULL TIME. `tallyInto`
 * tallies anything `hasStarted`, so a game sitting at half time contributes
 * its current score and its clubs already read "P 4". `groupComplete` is
 * stricter and quite rightly: a semi-final line-up must not be drawn from a
 * score that can still change. The two disagreeing is correct, and it is also
 * invisible — the group looks played out while the knockout slots refuse to
 * resolve, with nothing on screen connecting the two.
 *
 * That exact state was reported from the dry run: Group B read P 4, W, D, L
 * and points for all three clubs, and the semi-finals still said "Winner B".
 * One match had been left at half time.
 *
 * Returns [] until EVERY match in the group has kicked off, because before
 * that the table is visibly unfinished and saying so is noise — the same
 * reasoning that keeps mid-group ties quiet. It speaks only when the table
 * has stopped admitting that it is not final.
 */
export function groupHeldOpenBy(matches, group) {
  const ms = (matches || []).filter(m => m.stage === group);
  if (!ms.length || !ms.every(hasStarted)) return [];
  return ms.filter(m => m.status !== 'full_time' && !m.ff);
}

/** Both groups played out. From this point Sunday is the day that matters,
 *  which is when the Fixtures tab should stop opening on Saturday. */
export const groupStageComplete = (matches) =>
  ['A', 'B'].every(g => groupComplete(matches || [], g));

/** Adjacent clubs the rules could not separate, once the group is over.
 *  Mid-group ties are transient noise and are deliberately not reported. */
export function unresolvedPairs(teams, matches, group, ties = []) {
  if (!groupComplete(matches, group)) return [];
  const rows = standings(teams, matches, group, ties);
  const out = [];
  // Only pairs that decide qualification: 1st/2nd or 2nd/3rd. A 3rd/4th tie
  // sends nobody through, so the rules require no shoot-out and none is
  // offered — those clubs simply stay marked level.
  for (let i = 0; i <= 1 && i < rows.length - 1; i++)
    if (rows[i].unresolved && rows[i + 1].unresolved
        && rows[i].pts === rows[i + 1].pts)
      out.push({ i, a: rows[i], b: rows[i + 1] });
  return out;
}

/** Who fills each knockout slot: a manual override if one is set, else the
 *  group tables — but ONLY once the group is complete and the rules have
 *  genuinely separated the top two. Until then the slot stays open, so a
 *  club never appears in a semi-final it has not yet earned. */
export function resolveSlots(teams, matches, overrides = {}, ties = []) {
  const live = (r) => !r.team.disqualified;

  const decided = (g) => {
    if (!groupComplete(matches, g)) return null;
    const rows = standings(teams, matches, g, ties).filter(live);
    if (rows[0]?.unresolved || rows[1]?.unresolved) return null;
    return rows;
  };

  const A = decided('A'), B = decided('B');
  const pick = (key, fallback) => overrides[key] || fallback || null;
  const sf1 = matches.find(m => m.stage === 'SF1');
  const sf2 = matches.find(m => m.stage === 'SF2');

  return {
    sf1_home: pick('sf1_home', A?.[0]?.team.id),
    sf1_away: pick('sf1_away', B?.[1]?.team.id),
    sf2_home: pick('sf2_home', B?.[0]?.team.id),
    sf2_away: pick('sf2_away', A?.[1]?.team.id),
    final_home: pick('final_home', winnerOf(sf1)),
    final_away: pick('final_away', winnerOf(sf2)),
  };
}

/** Canonical fixture order: day, kick-off, pitch. The snapshot must never be
 *  trusted for ordering — Postgres moves updated rows, so without this the
 *  matches being played kept sinking to the bottom of the list. */
export const fixtureOrder = (a, b) =>
  a.day - b.day
  || String(a.kickoff).localeCompare(String(b.kickoff))
  || String(a.pitch).localeCompare(String(b.pitch));

/* ── scorer lines, FotMob-style ──────────────────────────── */
/** Chronological key for a minute label: "20+2" sorts before "21". */
export function minuteKey(label) {
  const m = /^(\d+)(?:\+(\d+))?/.exec(String(label || ''));
  if (!m) return 0;
  return Number(m[1]) * 100 + Number(m[2] || 0);
}

/**
 * The lines under a team's score: one per scorer with every minute they
 * scored, own goals credited to the benefiting side and marked, and any
 * unattributed goals collapsed into a bare line of minutes.
 * Returns [{ name|null, og, mins: ['12\u2032', ...] }] in chronological order.
 */
export function scorerLines(events, matchId, sideKey, nameOf) {
  const mine = (events || []).filter(e =>
    e.m === matchId && !e.voided &&
    ((e.t === 'goal' && e.s === sideKey) ||
     (e.t === 'own_goal' && e.s && e.s !== sideKey)));

  const groups = new Map();
  for (const e of mine) {
    const og = e.t === 'own_goal';
    const name = e.p ? (nameOf ? nameOf(e.p) : e.p) : null;
    const key = (og ? 'og:' : 'g:') + (name ?? '\u2205');
    if (!groups.has(key)) groups.set(key, { name, og, mins: [], pid: e.p ?? null });
    groups.get(key).mins.push(e.min || '');
  }

  const out = [...groups.values()];
  for (const g of out) g.mins.sort((a, b) => minuteKey(a) - minuteKey(b));
  out.sort((a, b) => minuteKey(a.mins[0]) - minuteKey(b.mins[0]));
  return out;
}

/* ── the archive trophy cabinet ───────────────────────────── */
/**
 * The archive records awards under the names its sources used; the live app
 * has its own three trophies. This is the mapping between them, and the only
 * place it is stated.
 *
 * `most_clean_sheets` is a club award in the archive while the golden glove
 * goes to a keeper, which is exactly the mismatch the live app already
 * handles by having an organiser name the winner. Treated as the club honour
 * it actually is.
 *
 * `golden_glove` is the award itself, named to a player — COFTA 2026's Shaddy
 * Farid (0056). Stored under its own type rather than as most_clean_sheets,
 * because nobody said it was given for clean sheets and the label would claim
 * it was. A shared award is two rows, and lands in both clubs' cabinets.
 */
export const ARCHIVE_TROPHY = {
  top_scorer:               'golden_boot',
  top_goalscorer:           'golden_boot',
  player_of_the_tournament: 'player_of_tournament',
  most_clean_sheets:        'golden_glove',
  golden_glove:             'golden_glove',
};

/** Which published boards can stand in for a trophy nobody formally awarded. */
const BOARD_TROPHY = {
  goalscorer:   'golden_boot',
  clean_sheets: 'golden_glove',
};

/**
 * One club's whole archive record.
 *
 * Finals first — every edition they won or lost, newest first. Then the
 * individual honours their players took. Then the editions they entered and
 * neither won nor lost the final of, so a cabinet is quiet about a barren
 * year rather than silent about the club's history.
 *
 * B teams are their own club here. They inherit a parent's crest for display
 * and nothing else: a B team's results are never folded into the A team's,
 * because they are different sides that have met each other.
 *
 * TOPPING THE BOARD COUNTS AS WINNING THE TROPHY, for finished tournaments.
 * Organiser ruling, 2026-08-21. These competitions gave the golden boot to
 * whoever finished top of the scoring; that a particular year's write-up
 * records the board and not the ceremony is a gap in the paperwork, not
 * evidence that nobody got it. The cabinet used to hedge with a small "led"
 * pill and a footnote saying leading is not winning — technically defensible,
 * and it meant a reader had to decode a caveat to be told something the
 * organiser considers plainly true.
 *
 * `source` still records where each honour came from ('award' or 'board'),
 * because provenance is worth keeping even when it is not displayed. Nothing
 * renders differently on it. This applies to the ARCHIVE only — nothing here
 * touches the live tournament, which has its own awards.
 */
export function trophyCabinet(teamId, {
  editions = [], entrants = [], awards = [], boards = [], category = null,
} = {}) {
  if (!teamId) return { finals: [], honours: [], alsoCompeted: [], entered: 0 };

  const byYear = (a, b) =>
    (b.year - a.year) || String(a.competition).localeCompare(String(b.competition));

  // A church that fields both sides is ONE row here, because it is one
  // church — SMPK won the Ark Cup and COSA. Without this filter a cabinet
  // pooled the two into a single trophy count, which is not a record either
  // side would recognise. Scoping to a category is the caller's decision;
  // passing none returns everything, which only the tests want.
  const inScope = category
    ? [...editions].filter(e => e.category === category)
    : [...editions];
  const sorted = inScope.sort(byYear);
  const byId = Object.fromEntries(sorted.map(e => [e.id, e]));
  const mine = new Set(sorted.map(e => e.id));
  awards = awards.filter(a => mine.has(a.edition_id));
  boards = boards.filter(b => mine.has(b.edition_id));
  entrants = entrants.filter(x => mine.has(x.edition_id));

  const finals = [];
  for (const e of sorted) {
    if (e.champion_team_id === teamId)      finals.push({ edition: e, result: 'champion' });
    else if (e.runner_up_team_id === teamId) finals.push({ edition: e, result: 'runner_up' });
  }

  const honours = [];
  for (const a of awards) {
    if (a.team_id !== teamId) continue;
    if (a.is_published_summary) continue;          // the flagged table, not the record
    const trophy = ARCHIVE_TROPHY[a.award_type];
    if (!trophy) continue;
    honours.push({
      edition: byId[a.edition_id] ?? null, editionId: a.edition_id, trophy,
      // Canonical spelling, falling back to the source's. A cabinet lists one
      // club's honours down the years, so it is exactly where two spellings of
      // one player read as two people: the 2014 report's "Chilaki" directly
      // above the same man's "Chilaka" in 2026.
      player: a.player_canonical || a.player_name || null,
      value: a.value ?? null, source: 'award',
    });
  }
  for (const b of boards) {
    if (b.team_id !== teamId || b.rank !== 1) continue;
    const trophy = BOARD_TROPHY[b.board_type];
    if (!trophy) continue;
    // don't repeat an honour that was actually awarded
    if (honours.some(h => h.editionId === b.edition_id && h.trophy === trophy)) continue;
    honours.push({
      edition: byId[b.edition_id] ?? null, editionId: b.edition_id, trophy,
      player: b.player_name ?? null, value: b.value ?? null, source: 'board',
    });
  }
  honours.sort((x, y) => byYear(x.edition ?? { year: 0 }, y.edition ?? { year: 0 }));

  const inFinal = new Set(finals.map(f => f.edition.id));
  const entered = entrants.filter(x => x.team_id === teamId).map(x => x.edition_id);
  const enteredSet = new Set(entered);
  const alsoCompeted = sorted.filter(e => enteredSet.has(e.id) && !inFinal.has(e.id));

  return { finals, honours, alsoCompeted, entered: enteredSet.size };
}

/**
 * A competition's champions list: every club that has won it, most titles
 * first, with the years they won.
 *
 * No places are assigned. This is a list, not a league — calling
 * a three-time winner "second" behind a four-time winner reads like a
 * standing that was never played for. The count and the years say it.
 *
 * Ties break on the most recent title, which is always decisive within one
 * competition because only one club wins it in any given year.
 */
export function champions(editions = []) {
  const by = new Map();
  for (const e of (editions || [])) {
    if (!e?.champion_team_id) continue;
    const row = by.get(e.champion_team_id)
      ?? { teamId: e.champion_team_id, titles: 0, years: [] };
    row.titles++;
    row.years.push(e.year);
    by.set(e.champion_team_id, row);
  }
  const rows = [...by.values()];
  for (const r of rows) r.years.sort((a, b) => b - a);
  rows.sort((a, b) => (b.titles - a.titles) || (b.years[0] - a.years[0]));
  return rows;
}

/**
 * A club's titles broken down by competition — "1 COFTA, 0 CONAFA, 1 Ark Cup".
 *
 * EVERY COMPETITION IN SCOPE IS RETURNED, INCLUDING THE ZEROS, and that is the
 * point of the function rather than an accident of it. A cabinet listing only
 * what a club has won says nothing about what it has not, and for a tournament
 * whose clubs meet each other every year the gaps are half the story. A zero is
 * a fact; an absent row is silence.
 *
 * The list comes from the editions themselves, not from a hard-coded set of
 * competitions, so a competition added to the archive appears here without this
 * function being touched — and one that has no editions in the category never
 * shows up as a phantom zero.
 *
 * Ordered the same way the History index orders competitions: most editions
 * first, ties to the older competition, then by name. That rule is "how
 * seasoned is it", and the club page and the index must not disagree about it.
 */
export function titlesByCompetition(teamId, { editions = [], category = null } = {}) {
  const inScope = (editions || []).filter(e =>
    e?.competition && (!category || e.category === category));

  const by = new Map();
  for (const e of inScope) {
    const row = by.get(e.competition)
      ?? { competition: e.competition, titles: 0, years: [], played: 0, firstYear: Infinity };
    row.played++;
    if (Number.isFinite(e.year) && e.year < row.firstYear) row.firstYear = e.year;
    if (teamId && e.champion_team_id === teamId) { row.titles++; row.years.push(e.year); }
    by.set(e.competition, row);
  }

  const rows = [...by.values()];
  for (const r of rows) r.years.sort((a, b) => b - a);
  rows.sort((a, b) =>
    (b.played - a.played)
    || (a.firstYear - b.firstYear)
    || String(a.competition).localeCompare(String(b.competition)));
  return rows;
}

/**
 * Who currently holds a competition — the champion of its most recent
 * edition. They hold it until the next one is played, which is why this is
 * the reigning champion rather than merely the last winner.
 */
export function reigningChampion(editions = []) {
  const played = (editions || []).filter(e => e?.champion_team_id);
  if (!played.length) return null;
  const latest = played.reduce((a, b) => (b.year > a.year ? b : a));
  return { teamId: latest.champion_team_id, year: latest.year, edition: latest };
}

/* ── archive scorer lines ─────────────────────────────────── */
/**
 * The scorers under an archive scoreline, split into the two columns a
 * football scoreboard uses: home on the left, away on the right, each
 * player's minutes collapsed onto one line.
 *
 * The club is not named on a goal line. A match has exactly two clubs and
 * both are already on the row above with their crests, so repeating the full
 * church name under every goal said nothing, and wrapped to two lines while
 * saying it.
 *
 * OWN GOALS CANNOT BE PLACED BY `team_id`, because the archive does not mean
 * the same thing by it twice. In CONAFA26-A-R3-03 the id is the side the goal
 * counted for — six normal goals plus one own goal makes the published 7-0.
 * In ARK26-L07 it is the side that conceded it: 0-3, with the away side's one
 * normal goal plus two own goals making three. Guessing wrong would credit a
 * goal to the wrong club on its own record, so the side comes from the
 * scoreline instead: whichever side's normal goals fall short of its
 * published score by exactly the number of own goals is the side they counted
 * for. When that is ambiguous — or a goal names no club at all, which happens
 * ten times in the archive — it goes to `unplaced` and is shown apart rather
 * than attributed to a guess.
 *
 * Returns { home, away, unplaced }, each a list of
 * { name, kind, mins, count } in chronological order.
 */
export function archScorerLines(goals = [], match = {}) {
  const SCORED = ['goal', 'penalty_goal'];
  const list = (goals || []).filter(g =>
    SCORED.includes(g?.event_type) || g?.event_type === 'own_goal');
  const home = [], away = [], unplaced = [];

  const ogs = list.filter(g => g.event_type === 'own_goal');
  for (const g of list.filter(g => SCORED.includes(g.event_type))) {
    if (g.team_id && g.team_id === match.home_team_id) home.push(g);
    else if (g.team_id && g.team_id === match.away_team_id) away.push(g);
    else unplaced.push(g);
  }

  if (ogs.length) {
    const short = (score, scored) => (score == null ? null : score - scored);
    const hs = short(match.home_score, home.length);
    const as = short(match.away_score, away.length);
    // One side accounts for all of them and the other is already square.
    // Anything less certain than that is not attributed to either.
    if (hs === ogs.length && as === 0) home.push(...ogs);
    else if (as === ogs.length && hs === 0) away.push(...ogs);
    else unplaced.push(...ogs);
  }

  return {
    home: archGoalGroups(home),
    away: archGoalGroups(away),
    unplaced: archGoalGroups(unplaced),
  };
}

/** Collapse one column's goals into a line per scorer, chronologically. */
function archGoalGroups(goals) {
  const out = new Map();
  for (const g of goals) {
    const kind = g.event_type === 'own_goal' ? 'og'
               : g.event_type === 'penalty_goal' ? 'pen' : '';
    const name = g.player_name || null;
    const key = kind + ' ' + (name ?? '(none)');
    if (!out.has(key)) out.set(key, { name, kind, mins: [], count: 0 });
    const row = out.get(key);
    row.count++;
    if (g.minute) row.mins.push(String(g.minute));
  }
  const rows = [...out.values()];
  for (const r of rows) r.mins.sort((a, b) => minuteKey(a) - minuteKey(b));
  // A goal with no minute sorts last: it is not known to have come early.
  rows.sort((a, b) => (a.mins.length ? minuteKey(a.mins[0]) : Infinity)
                    - (b.mins.length ? minuteKey(b.mins[0]) : Infinity));
  return rows;
}

/* ── who has played for a club, as far as the archive knows ── */
/**
 * Every player the archive records against one club, newest-first by goals.
 *
 * THIS IS NOT A SQUAD LIST AND MUST NEVER BE PRESENTED AS ONE. There are no
 * archive team sheets — five of the thirty-seven editions carry match detail
 * at all, and the rest are a year and a champion. What comes back is everyone
 * who did something the records kept: scored, assisted, was booked, appeared
 * on a leaderboard, or won an award. A player who turned out every year and
 * never scored is invisible here, and the view says so in plain words.
 *
 * OWN GOALS ARE EXCLUDED FROM ATTRIBUTION. `team_id` on an own-goal row means
 * two different things across the archive — sometimes the scorer's club,
 * sometimes the club credited with the goal — which is why `archScorerLines`
 * places them by scoreline instead. Trusting it here would file a player under
 * a club they never played for, which is a worse error than omitting them.
 *
 * Assists count as an appearance: the assister on a goal is a teammate of the
 * scorer, so the attribution is sound even though the row has no team of its
 * own.
 */
export function teamRoster(teamId, {
  events = [], matches = [], boards = [], awards = [], editions = [], category = null,
} = {}) {
  if (!teamId) return [];

  const inScope = category ? editions.filter(e => e.category === category) : editions;
  const edById = Object.fromEntries(inScope.map(e => [e.id, e]));
  const mine = new Set(inScope.map(e => e.id));
  const edOfMatch = Object.fromEntries(matches.map(m => [m.id, m.edition_id]));

  const rows = new Map();
  const touch = (rawName, editionId) => {
    const name = String(rawName ?? '').trim();
    if (!name || !mine.has(editionId)) return null;
    const key = name.toLocaleLowerCase();
    if (!rows.has(key)) rows.set(key, { name, goals: 0, assists: 0, cards: 0, editionIds: new Set() });
    const r = rows.get(key);
    r.editionIds.add(editionId);
    return r;
  };

  for (const e of events) {
    if (e.event_type === 'own_goal') continue;
    const ed = edOfMatch[e.match_id];
    if (e.team_id === teamId) {
      const r = touch(e.player_canonical || e.player_name, ed);
      if (r) {
        if (e.event_type === 'goal' || e.event_type === 'penalty_goal') r.goals++;
        else if (e.event_type === 'yellow_card' || e.event_type === 'red_card') r.cards++;
      }
      const a = touch(e.assist_canonical || e.assist_player, ed);
      if (a) a.assists++;
    }
  }
  for (const b of boards) {
    if (b.team_id === teamId) touch(b.player_canonical || b.player_name, b.edition_id);
  }
  for (const a of awards) {
    if (a.team_id === teamId) touch(a.player_canonical || a.player_name, a.edition_id);
  }

  return [...rows.values()]
    .map(r => ({
      ...r,
      // Newest edition first, so a player's line opens on what they did most
      // recently rather than on something from 2014.
      editions: [...r.editionIds]
        .map(id => edById[id]).filter(Boolean)
        .sort((x, y) => (y.year - x.year)
          || String(x.competition).localeCompare(String(y.competition))),
    }))
    .map(({ editionIds, ...r }) => r)
    .sort((a, b) => (b.goals - a.goals) || (b.assists - a.assists)
      || a.name.localeCompare(b.name));
}
