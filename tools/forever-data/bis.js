#!/usr/bin/env node
// Builds Libs/LibForeverTrinketData-1.0/Data/BiS.lua from Wowhead's WoW Forever
// Best in Slot guides (wowhead.com/forever/guide/classes/<class>/<spec>/bis-gear):
// per guide, the trinkets of its trinket table in the guide's order, with
// their tier (BiS, Great, Good, ...).
//   node bis.js            pages cached in cache/bis/ are not fetched again
//   node bis.js --refresh  fetch every page again
'use strict';
const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, '..', '..', 'Libs', 'LibForeverTrinketData-1.0', 'Data', 'BiS.lua');
const CACHE = path.join(__dirname, 'cache', 'bis');
const BASE = 'https://www.wowhead.com/forever/guide/classes/';
const DELAY_MS = 800;

// guide key -> page path; the key is what lib:GetBiSTrinkets takes
const GUIDES = {
  'warrior/arms': 'warrior/arms/bis-gear',
  'warrior/fury': 'warrior/fury/bis-gear',
  'warrior/protection': 'warrior/protection/bis-gear',
  'paladin/holy': 'paladin/holy/bis-gear',
  'paladin/protection': 'paladin/protection/bis-gear',
  'paladin/retribution': 'paladin/retribution/bis-gear',
  'hunter/beast-mastery': 'hunter/beast-mastery/bis-gear',
  'hunter/marksmanship': 'hunter/marksmanship/bis-gear',
  'hunter/survival': 'hunter/survival/bis-gear',
  'rogue/assassination': 'rogue/assassination/bis-gear',
  'rogue/combat': 'rogue/combat/bis-gear',
  'rogue/subtlety': 'rogue/subtlety/bis-gear',
  'priest/discipline': 'priest/discipline/bis-gear',
  'priest/holy': 'priest/holy/bis-gear',
  'priest/shadow': 'priest/shadow/bis-gear',
  'shaman/elemental': 'shaman/elemental/bis-gear',
  'shaman/enhancement': 'shaman/enhancement/bis-gear',
  'shaman/restoration': 'shaman/restoration/bis-gear',
  'mage/arcane': 'mage/arcane/bis-gear',
  'mage/fire': 'mage/fire/bis-gear',
  'mage/frost': 'mage/frost/bis-gear',
  'warlock/affliction': 'warlock/affliction/bis-gear',
  'warlock/demonology': 'warlock/demonology/bis-gear',
  'warlock/destruction': 'warlock/destruction/bis-gear',
  'druid/balance': 'druid/balance/bis-gear',
  'druid/feral-dps': 'druid/feral/bis-gear-dps',
  'druid/feral-tank': 'druid/feral/bis-gear-tank',
  'druid/restoration': 'druid/restoration/bis-gear',
};

// The guides' rank column is free text ("BiS", "Defensive BiS", "BiS - HP", "Alternative BiS", "Great",
// "BiS against Undead", "Heavy AoE", ...): 1 BiS, 2 Great or alternative BiS, 3 Good, 4 situational and the rest
function Tier(rank) {
  const r = ' ' + rank.toLowerCase().replace(/\[[^\]]*\]/g, ' ').replace(/[^a-z]+/g, ' ').trim() + ' ';
  if (/ (against|situational|vs) /.test(r)) return 4;
  if (/ alternative (bis|best in slot) /.test(r)) return 2;
  if (/ (bis|best in slot) /.test(r)) return 1;
  if (/ great /.test(r)) return 2;
  if (/ good /.test(r)) return 3;
  return 4;
}

const sleep = ms => new Promise(r => setTimeout(r, ms));

async function Get(url) {
  for (let attempt = 1; attempt <= 4; attempt++) {
    try {
      const r = await fetch(url, { headers: { 'User-Agent': 'Mozilla/5.0' } });
      if (r.status === 404) return null;
      if (r.ok) return await r.text();
    } catch (e) { /* network: retry */ }
    await sleep(5000 * attempt);
  }
  return undefined;
}

// The guide's markup sits in the page as an escaped string: [h3 ...]...[/h3], [tr][td]...[/td][/tr]
function Unescape(s) {
  return s.split('\\r\\n').join('\n').split('\\/').join('/').split('\\"').join('"');
}

// The trinket section: from the heading that names trinkets to the next heading
function TrinketSection(markup) {
  const re = /\[h[23][^\]]*\]([^[]*)\[\/h[23]\]/g;
  let m, start = -1;
  while ((m = re.exec(markup))) {
    if (start < 0 && /trinket/i.test(m[1])) start = m.index;
    else if (start >= 0) return markup.slice(start, m.index);
  }
  return start >= 0 ? markup.slice(start) : null;
}

// Rows [tr][td]rank[/td][td][item=ID]...[/td]...[/tr], in order; an item listed twice keeps its first rank
function Parse(section) {
  const rows = [];
  const seen = new Set();
  const rowRe = /\[tr\]([\s\S]*?)\[\/tr\]/g;
  let m;
  while ((m = rowRe.exec(section))) {
    const cells = [...m[1].matchAll(/\[td[^\]]*\]([\s\S]*?)\[\/td\]/g)].map(c => c[1]);
    if (cells.length < 2) continue;
    const item = cells[1].match(/\[item=(\d+)/) || cells.slice(1).join(' ').match(/\[item=(\d+)/);
    if (!item) continue;
    const id = Number(item[1]);
    if (seen.has(id)) continue;
    seen.add(id);
    rows.push({ id, tier: Tier(cells[0]), rank: cells[0].replace(/\[[^\]]*\]/g, '').trim() });
  }
  return rows;
}

async function main() {
  const refresh = process.argv.includes('--refresh');
  fs.mkdirSync(CACHE, { recursive: true });
  const today = new Date().toISOString().slice(0, 10);
  const out = {};
  for (const [key, page] of Object.entries(GUIDES)) {
    const file = path.join(CACHE, key.replace('/', '_') + '.html');
    let html = (!refresh && fs.existsSync(file)) ? fs.readFileSync(file, 'utf8') : null;
    if (!html) {
      html = await Get(BASE + page);
      await sleep(DELAY_MS);
      if (!html) { console.log(`${key}: no page (${html === null ? '404' : 'failed'})`); continue; }
      fs.writeFileSync(file, html);
    }
    const section = TrinketSection(Unescape(html));
    if (!section) { console.log(`${key}: no trinket section`); continue; }
    const rows = Parse(section);
    if (rows.length === 0) { console.log(`${key}: no trinket rows`); continue; }
    out[key] = rows;
    console.log(`${key}: ${rows.map(r => `${r.id}(${r.rank || '?'})`).join(' ')}`);
  }

  let lua = `-- LibForeverTrinketData-1.0: trinkets of Wowhead's WoW Forever Best in Slot guides
-- Generated by tools/forever-data/bis.js on ${today}. Do not edit by hand.
-- BiS[guide] = { { itemID, tier }, ... } in the guide's order; tier 1 BiS,
-- 2 Great, 3 Good, 4 the rest. Guide keys: "shaman/elemental", "druid/feral-dps", ...
local lib = LibStub and LibStub("LibForeverTrinketData-1.0", true)
if not lib then return end
lib.BiSDate = "${today}"
lib.BiS = {
`;
  for (const key of Object.keys(out).sort()) {
    lua += `    ["${key}"] = { ${out[key].map(r => `{ ${r.id}, ${r.tier} }`).join(', ')} },\n`;
  }
  lua += '}\n';
  fs.writeFileSync(OUT, lua);
  console.log(`wrote ${path.relative(process.cwd(), OUT)}: ${Object.keys(out).length} guides`);
}

main();
