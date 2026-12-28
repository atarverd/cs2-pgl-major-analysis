// Reads cached HTML in data/html/ and prints the next set of page paths to fetch, as JSON.
//   node scraper/build-queue.js matches   -> match pages from the 3 results pages
//   node scraper/build-queue.js maps      -> map stats + economy pages from cached match pages
//   node scraper/build-queue.js players   -> player profile pages from cached match pages
const cheerio = require('cheerio');
const fs = require('fs');
const path = require('path');

const HTML_DIR = path.join(__dirname, '..', 'data', 'html');
const EVENT_IDS = ['9303', '9304', '8302'];

const load = (file) => cheerio.load(fs.readFileSync(path.join(HTML_DIR, file), 'utf8'));
const files = fs.readdirSync(HTML_DIR);
const matchFiles = files.filter((f) => f.startsWith('matches__'));

function matchPages() {
  const out = new Set();
  for (const id of EVENT_IDS) {
    const $ = load(`results_event_${id}.html`);
    $('.result-con a.a-reset').each((i, a) => out.add($(a).attr('href')));
  }
  return [...out];
}

function mapPages() {
  const out = [];
  for (const f of matchFiles) {
    const $ = load(f);
    $('a[href*="/stats/matches/mapstatsid/"]').each((i, a) => {
      const href = $(a).attr('href');
      out.push(href, href.replace('/stats/matches/mapstatsid/', '/stats/matches/economy/mapstatsid/'));
    });
  }
  return [...new Set(out)];
}

function playerPages() {
  const out = new Set();
  for (const f of matchFiles) {
    const $ = load(f);
    // only players in the two lineups, not the "related players" links elsewhere on the page
    $('.lineups a[href^="/player/"]').each((i, a) => out.add($(a).attr('href')));
  }
  return [...out];
}

const mode = process.argv[2];
const pages = { matches: matchPages, maps: mapPages, players: playerPages }[mode]();
console.log(JSON.stringify(pages));
console.error(`${pages.length} pages`);
