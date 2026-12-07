// check_engine.mjs : the browser engine (dietview.js) against DietView in R.
// For every predator, the within-rank tables computed in JavaScript from the
// exported records must equal dv_rank_table() (written by export_sgsl.R to
// reference/r_reference.json), and the digestion profile must equal
// dv_digestion_diagnostic().
//   node data-raw/cadi_explorer/check_engine.mjs <site_dir> <reference.json>
import fs from "node:fs";
import path from "node:path";
import * as dv from "./dietview.js";

const site = process.argv[2] || "pkgdown/assets/cadi-explorer";
const refFile = process.argv[3];
const man = JSON.parse(fs.readFileSync(path.join(site, "data/manifest.json"), "utf8"));
const ref = JSON.parse(fs.readFileSync(refFile, "utf8"));
const ranks = man.ranks, labels = man.rank_labels;
const close = (a, b, tol = 1e-6) => Math.abs((a ?? 0) - (b ?? 0)) <= tol * Math.max(1, Math.abs(b ?? 0));
let nCmp = 0, bad = [];
for (const p of man.predators) {
  const pay = JSON.parse(fs.readFileSync(path.join(site, "data/predators", p.slug + ".json"), "utf8"));
  const recs = dv.decodeRows(pay);
  const R = ref[p.slug];
  for (const lab of labels) {
    const js = new Map(dv.rankTable(recs, ranks, labels, lab).map(r => [r.taxon, r]));
    for (const r of R.rank_tables[lab]) {
      const j = js.get(r.label); nCmp++;
      if (!j) { bad.push(`${p.slug} ${lab} ${r.label}: missing in JS`); continue; }
      const pairs = [["items", j.items, r.value_item], ["occ", j.occ, r.value_occ],
        ["pctOcc", j.pctOcc, r.pct_occ], ["weight", j.weight, r.value_w], ["pctW", j.pctW, r.pct_w]];
      for (const [k, a, b] of pairs) if (!close(a, b, 1e-4)) bad.push(`${p.slug} ${lab} ${r.label} ${k}: JS ${a} R ${b}`);
    }
    if (js.size !== R.rank_tables[lab].length) bad.push(`${p.slug} ${lab}: ${js.size} JS rows, ${R.rank_tables[lab].length} R rows`);
  }
  const dg = dv.digestionDiagnostic(recs, ranks, labels);
  for (const row of R.digestion) {
    const lev = dg.data.find(x => x.level === row.digestion); nCmp++;
    const c = lev && lev.byRank.find(x => x.cat === row.finest_rank);
    if (!c) { bad.push(`${p.slug} digestion ${row.digestion} ${row.finest_rank}: missing`); continue; }
    if (!close(c.pRec, row.p_records, 1e-4) || c.n !== row.n_records)
      bad.push(`${p.slug} digestion ${row.digestion} ${row.finest_rank}: JS ${c.pRec} R ${row.p_records}`);
  }
}
console.log(`${nCmp} comparisons, ${bad.length} differences`);
bad.slice(0, 20).forEach(b => console.log("  " + b));
process.exit(bad.length ? 1 : 0);
