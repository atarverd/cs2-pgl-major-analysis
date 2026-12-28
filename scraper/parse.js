// Parses cached HLTV HTML (data/html/) into flat, un-normalized CSV files.
//   node scraper/parse.js <out_dir>
const cheerio = require('cheerio');
const fs = require('fs');
const path = require('path');

const HTML_DIR = path.join(__dirname, '..', 'data', 'html');
const OUT_DIR = path.resolve(process.argv[2] || path.join(__dirname, '..', 'data', '_answer_key', 'clean'));

const EVENTS = [
  { id: '9303', file: 'events__9303__pgl-major-singapore-2026-stage-1.html' },
  { id: '9304', file: 'events__9304__pgl-major-singapore-2026-stage-2.html' },
  { id: '8302', file: 'events__8302__pgl-major-singapore-2026.html' },
];

const files = fs.readdirSync(HTML_DIR);
const load = (file) => cheerio.load(fs.readFileSync(path.join(HTML_DIR, file), 'utf8'));
const txt = (s) => (s || '').replace(/\s+/g, ' ').trim();
const idFromHref = (href) => (href ? href.split('/')[2] : '');
// "/stats/matches/mapstatsid/245117/m80-vs-100-thieves" -> "stats__matches__mapstatsid__245117__m80-vs-100-thieves.html"
const fileFor = (href) => href.replace(/^\/+/, '').replace(/[?&=]/g, '_').replace(/\//g, '__').slice(0, 200) + '.html';

function writeCsv(name, rows) {
  if (!rows.length) return console.warn(`${name}: no rows`);
  const cols = Object.keys(rows[0]);
  const esc = (v) => {
    const s = v === null || v === undefined ? '' : String(v);
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  const body = [cols.join(','), ...rows.map((r) => cols.map((c) => esc(r[c])).join(','))].join('\n');
  fs.writeFileSync(path.join(OUT_DIR, name), body + '\n');
  console.log(`${name}: ${rows.length} rows`);
}

// ---------- events: teams attending (with rankings + lineup) and prize distribution ----------
const eventTeams = [];
const prizes = [];
const eventNames = {};

for (const ev of EVENTS) {
  const $ = load(ev.file);
  const eventName = txt($('.event-hub-title').first().text());
  eventNames[ev.id] = eventName;

  $('.teams-attending .team-box').each((i, box) => {
    const b = $(box);
    const teamLink = b.find('.team-name a').first();
    const players = b
      .find('.lineup-box .player')
      .map((j, p) => ({
        player_id: idFromHref($(p).find('a').attr('href')),
        nickname: txt($(p).find('a').text()),
        country: $(p).find('img.flag').attr('title') || '',
      }))
      .get();
    const coach = txt(b.find('.coach-text a').text());
    const qualifiedVia = txt(b.find('.sub-text.event-text').text());
    for (const p of players) {
      eventTeams.push({
        event_id: ev.id,
        event_name: eventName,
        team_id: idFromHref(teamLink.attr('href')),
        team_name: txt(b.find('.team-name .text').text()),
        hltv_rank_at_event_start: txt(b.find('.event-world-rank').text()),
        vrs_rank_at_event_start: txt(b.find('.event-vrs-rank').text()),
        qualified_via: qualifiedVia,
        player_id: p.player_id,
        player_nickname: p.nickname,
        player_country: p.country,
        coach,
      });
    }
  });

  $('.placement').each((i, pl) => {
    const p = $(pl);
    const prizeCells = p.children('div.prize');
    prizes.push({
      event_id: ev.id,
      event_name: eventName,
      team_id: idFromHref(p.find('.team a[href^="/team/"]').attr('href')),
      team_name: txt(p.find('.team a').text()),
      placement: txt(p.children('div').eq(1).text()),
      prize_money: txt(prizeCells.eq(0).text()),
      next_stage: txt(p.find('.spot-prizes').text()),
    });
  });
}

// ---------- matches, vetoes, maps (from match pages) ----------
const matches = [];
const vetoes = [];
const maps = [];

const matchFiles = files.filter((f) => f.startsWith('matches__'));
for (const f of matchFiles) {
  const $ = load(f);
  const matchId = f.split('__')[1];
  const eventHref = $('.timeAndEvent .event a').attr('href');
  const eventId = idFromHref(eventHref);
  const team = (n) => $(`.teamsBox .team`).eq(n - 1);
  const teamInfo = (n) => ({
    id: idFromHref(team(n).find('a[href^="/team/"]').attr('href')),
    name: txt(team(n).find('.teamName').text()),
    score: txt(team(n).find('.won, .lost, .tie').first().text()),
    country: team(n).find('img').first().attr('title') || '',
  });
  const t1 = teamInfo(1);
  const t2 = teamInfo(2);
  const lineupRanks = $('.lineups .lineup')
    .map((i, l) => txt($(l).find('.box-headline').text()))
    .get();
  const rankFor = (teamName, kind) => {
    const h = lineupRanks.find((s) => s.startsWith(teamName)) || '';
    const m = h.match(new RegExp(`${kind}: (#\\d+)`));
    return m ? m[1] : '';
  };

  // two .veto-box blocks: one with the format description, one with the numbered veto steps
  const vetoBoxes = $('.veto-box').toArray().map((b) => $(b));
  const formatBox = vetoBoxes.find((b) => !/^\s*1\./.test(b.text()));
  const formatText = formatBox ? txt(formatBox.text()) : '';
  const vetoText = vetoBoxes.find((b) => /^\s*1\./.test(b.text())) || null;

  matches.push({
    match_id: matchId,
    event_id: eventId,
    event_name: txt($('.timeAndEvent .event').text()),
    match_url: `https://www.hltv.org/matches/${matchId}/${f.split('__')[2].replace(/\.html$/, '')}`,
    date_unix_ms: $('.timeAndEvent .date').attr('data-unix'),
    date_text: txt($('.timeAndEvent .date').text()),
    time_text: txt($('.timeAndEvent .time').text()),
    format_description: formatText,
    team1_id: t1.id,
    team1_name: t1.name,
    team1_country: t1.country,
    team1_hltv_rank: rankFor(t1.name, 'HLTV'),
    team1_vrs_rank: rankFor(t1.name, 'VRS'),
    team2_id: t2.id,
    team2_name: t2.name,
    team2_country: t2.country,
    team2_hltv_rank: rankFor(t2.name, 'HLTV'),
    team2_vrs_rank: rankFor(t2.name, 'VRS'),
    team1_maps_won: t1.score,
    team2_maps_won: t2.score,
    winner: Number(t1.score) > Number(t2.score) ? t1.name : t2.name,
  });

  if (vetoText) {
    vetoText.find('div').filter((i, d) => $(d).children('div').length === 0).each((i, d) => {
      const line = txt($(d).text()); // "1. 100 Thieves removed Cache"
      const m = line.match(/^(\d+)\. (?:(.+) (removed|picked) (.+)|(.+) was left over)$/);
      if (!m) return;
      vetoes.push({
        match_id: matchId,
        step: m[1],
        team_name: m[2] || '',
        action: m[3] || 'left over',
        map_name: m[4] || m[5],
        raw_text: line,
      });
    });
  }

  $('.mapholder').each((i, mh) => {
    const h = $(mh);
    const mapName = txt(h.find('.mapname').text());
    const statsHref = h.find('a.results-stats').attr('href') || '';
    const left = h.find('.results-left');
    const right = h.find('.results-right');
    // half scores: spans with class ct/t, team1 first: "(4:8; 2:5)" plus optional overtime groups
    const halfSpans = h.find('.results-center-half-score span.ct, .results-center-half-score span.t');
    const halves = halfSpans.map((j, s) => ({ v: txt($(s).text()), side: $(s).attr('class') })).get();
    // overtime rounds come as an extra "(7:4)" group without ct/t classes
    const halfText = txt(h.find('.results-center-half-score').text());
    const otMatch = halfText.match(/\)\s*\((\d+):(\d+)\)/);
    maps.push({
      match_id: matchId,
      mapstatsid: statsHref ? statsHref.split('/')[4] : '',
      map_number: i + 1,
      map_name: mapName,
      team1_name: txt(left.find('.results-teamname').text()),
      team1_score: txt(left.find('.results-team-score').text()),
      team2_name: txt(right.find('.results-teamname').text()),
      team2_score: txt(right.find('.results-team-score').text()),
      team1_starting_side: halves[0] ? halves[0].side.toUpperCase() : '',
      team1_first_half: halves[0]?.v ?? '',
      team2_first_half: halves[1]?.v ?? '',
      team1_second_half: halves[2]?.v ?? '',
      team2_second_half: halves[3]?.v ?? '',
      team1_overtime: otMatch ? otMatch[1] : '',
      team2_overtime: otMatch ? otMatch[2] : '',
      half_score_text: halfText,
      picked_by: left.hasClass('pick') ? txt(left.find('.results-teamname').text()) : right.hasClass('pick') ? txt(right.find('.results-teamname').text()) : 'decider',
      played: statsHref ? 'yes' : 'no',
      stats_url: statsHref ? `https://www.hltv.org${statsHref}` : '',
    });
  });
}

// ---------- per-map stats pages: player stats + round history + economy ----------
const playerStats = [];
const rounds = [];

for (const m of maps.filter((x) => x.stats_url)) {
  const href = m.stats_url.replace('https://www.hltv.org', '');
  const statsFile = fileFor(href);
  if (!files.includes(statsFile)) continue;
  const $ = load(statsFile);

  // map-level team stats row ("0.81 : 1.21 Team rating 3.0", ...)
  $('.match-info-row').each((i, r) => {
    const label = txt($(r).children('.bold').text());
    const val = txt($(r).find('.right').text());
    if (/rating/i.test(label)) m.team_rating_text = val;
    if (/First kills/i.test(label)) m.first_kills_text = val;
    if (/Clutches/i.test(label)) m.clutches_won_text = val;
  });

  const sideOf = (cls) => (/ctstats/.test(cls) ? 'CT' : /tstats/.test(cls) ? 'T' : 'Both');
  $('table.stats-table').each((i, tb) => {
    const table = $(tb);
    const teamName = txt(table.find('th.st-teamname').text());
    const side = sideOf(table.attr('class'));
    table.find('tbody tr').each((j, tr) => {
      const row = $(tr);
      const cell = (cls) => txt(row.find(`td.${cls}.traditional-data, td.${cls}:not(.eco-adjusted-data)`).first().text());
      playerStats.push({
        match_id: m.match_id,
        mapstatsid: m.mapstatsid,
        map_name: m.map_name,
        side,
        team_name: teamName,
        opponent_name: teamName === m.team1_name ? m.team2_name : m.team1_name,
        // stats links look like /stats/players/16599/swisher
        player_id: (row.find('td.st-player a').attr('href') || '').split('/')[3] || '',
        player_name: txt(row.find('td.st-player a').text()),
        kills_hs: cell('st-kills'),
        assists_flash: cell('st-assists'),
        deaths_traded: cell('st-deaths'),
        opening_kills_deaths: cell('st-opkd'),
        multi_kill_rounds: cell('st-mks'),
        kast: txt(row.find('td.st-kast.gtSmartphone-only.traditional-data').text()),
        clutches_won: cell('st-clutches'),
        adr: cell('st-adr'),
        round_swing: cell('st-roundSwing'),
        rating_3_0: cell('st-rating'),
      });
    });
  });

  // round history: one block for regulation, a second "Overtime" block if needed.
  // each block has one row per team; each img is one round, title = score after that round
  const outcomes = {};
  let roundOffset = 0;
  $('.round-history-con').each((b, con) => {
    let width = 0;
    $(con)
      .find('.round-history-team-row')
      .each((i, r) => {
        const teamName = $(r).find('img.round-history-team').first().attr('title') || '';
        const imgs = $(r).find('img.round-history-outcome');
        width = Math.max(width, imgs.length);
        imgs.each((k, im) => {
          const icon = ($(im).attr('src') || '').split('/').pop().replace('.svg', '');
          if (icon === 'emptyHistory') return;
          outcomes[roundOffset + k + 1] = { winner: teamName, outcome_icon: icon, score_after: $(im).attr('title') || '' };
        });
      });
    roundOffset += width;
  });

  // economy: equipment-categories tables (one per half / overtime), rows = team1, team2
  const econFile = fileFor(href.replace('/stats/matches/mapstatsid/', '/stats/matches/economy/mapstatsid/'));
  const econ = {};
  if (files.includes(econFile)) {
    const $e = load(econFile);
    let offset = 0;
    $e('table.equipment-categories').each((i, tb) => {
      let width = 0;
      $e(tb)
        .find('tr.team-categories')
        .each((j, tr) => {
          const teamName = $e(tr).find('td.team img').attr('title');
          const cells = $e(tr).find('td.equipment-category-td');
          width = Math.max(width, cells.length);
          cells.each((k, td) => {
            const roundNo = offset + k + 1;
            econ[roundNo] = econ[roundNo] || {};
            econ[roundNo][teamName] = {
              value: ($e(td).attr('title') || '').replace('Equipment value: ', ''),
              icon: ($e(td).find('img').attr('src') || '').split('/').pop().replace('.svg', ''),
            };
          });
        });
      offset += width;
    });
  }

  const roundNos = [...new Set([...Object.keys(outcomes), ...Object.keys(econ)].map(Number))].sort((a, b) => a - b);
  for (const n of roundNos) {
    const o = outcomes[n] || {};
    const e1 = (econ[n] || {})[m.team1_name] || {};
    const e2 = (econ[n] || {})[m.team2_name] || {};
    rounds.push({
      match_id: m.match_id,
      mapstatsid: m.mapstatsid,
      map_name: m.map_name,
      round_number: n,
      winner_team: o.winner || '',
      outcome: o.outcome_icon || '',
      score_after_round: o.score_after || '',
      team1_name: m.team1_name,
      team1_equipment_value: e1.value || '',
      team1_buy_icon: e1.icon || '',
      team2_name: m.team2_name,
      team2_equipment_value: e2.value || '',
      team2_buy_icon: e2.icon || '',
    });
  }
}

// ---------- player profiles ----------
const players = [];
for (const f of files.filter((x) => x.startsWith('player__'))) {
  const $ = load(f);
  players.push({
    player_id: f.split('__')[1],
    nickname: txt($('.playerNickname').first().text()),
    real_name: txt($('.playerRealname').first().text()),
    country: $('.player-summary-stat-box-left-flag img.flag, img.flag.player-summary-stat-box-left-flag').first().attr('title') || '',
    age: txt($('.playerAge [itemprop="text"]').first().text()),
    birth_date: txt($('.playerAge .dob-popup').text()).replace(/^Born\s*/, ''),
    current_team: txt($('.playerTeam a').first().text()),
    profile_url: `https://www.hltv.org/player/${f.split('__')[1]}/${f.split('__')[2].replace(/\.html$/, '')}`,
  });
}

fs.mkdirSync(OUT_DIR, { recursive: true });
writeCsv('matches.csv', matches);
writeCsv('match_maps.csv', maps);
writeCsv('vetoes.csv', vetoes);
writeCsv('player_map_stats.csv', playerStats);
writeCsv('rounds.csv', rounds);
writeCsv('event_teams.csv', eventTeams);
writeCsv('prizes.csv', prizes);
writeCsv('players.csv', players);
