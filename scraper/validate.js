// Completeness checks over the parsed CSVs:  node scraper/validate.js <csv_dir>
const fs = require('fs');
const path = require('path');
const dir = process.argv[2];

function readCsv(name) {
  const text = fs.readFileSync(path.join(dir, name), 'utf8').trim();
  const rows = [];
  let row = [], cur = '', q = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (q) {
      if (c === '"' && text[i + 1] === '"') { cur += '"'; i++; }
      else if (c === '"') q = false;
      else cur += c;
    } else if (c === '"') q = true;
    else if (c === ',') { row.push(cur); cur = ''; }
    else if (c === '\n') { row.push(cur); rows.push(row); row = []; cur = ''; }
    else cur += c;
  }
  row.push(cur); rows.push(row);
  const [head, ...body] = rows;
  return body.map((r) => Object.fromEntries(head.map((h, i) => [h, r[i]])));
}

const matches = readCsv('matches.csv');
const maps = readCsv('match_maps.csv').filter((m) => m.played === 'yes');
const ps = readCsv('player_map_stats.csv');
const rounds = readCsv('rounds.csv');
const players = readCsv('players.csv');
const issues = [];

for (const m of maps) {
  const both = ps.filter((p) => p.mapstatsid === m.mapstatsid && p.side === 'Both');
  if (both.length !== 10) issues.push(`map ${m.mapstatsid} ${m.map_name}: ${both.length} player rows (side=Both)`);
  const r = rounds.filter((x) => x.mapstatsid === m.mapstatsid);
  const expected = Number(m.team1_score) + Number(m.team2_score);
  if (r.length !== expected) issues.push(`map ${m.mapstatsid} ${m.map_name} ${m.team1_score}-${m.team2_score}: ${r.length} rounds (expected ${expected})`);
  const noWinner = r.filter((x) => !x.winner_team).length;
  const noEcon = r.filter((x) => !x.team1_equipment_value || !x.team2_equipment_value).length;
  if (noWinner) issues.push(`map ${m.mapstatsid}: ${noWinner} rounds without winner`);
  if (noEcon) issues.push(`map ${m.mapstatsid}: ${noEcon} rounds without economy`);
  if (!m.team_rating_text) issues.push(`map ${m.mapstatsid}: no team rating`);
}
const playerIds = new Set(players.map((p) => p.player_id));
const missingProfiles = [...new Set(ps.map((p) => p.player_id))].filter((id) => !playerIds.has(id));

console.log(`matches ${matches.length}, maps played ${maps.length}, player rows ${ps.length}, rounds ${rounds.length}, players ${players.length}`);
console.log(`players in stats without profile: ${missingProfiles.length}`);
console.log(`${issues.length} issues`);
console.log(issues.slice(0, 40).join('\n'));
