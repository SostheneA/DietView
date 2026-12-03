/* ============================================================================
 * dietview.js: shared, DOM-free compute engine (ES module)
 * ----------------------------------------------------------------------------
 * Faithful browser port of the DietView R core (dv_build_tree / dv_sunburst):
 *   - one prey record per row,
 *   - taxa rolled up across ranks,
 *   - importance = share WITHIN each rank (explicit "NA" category included, so
 *     every rank sums to 100%),
 *   - three currencies: distinct items / occurrence / weight.
 * Imported by the Quarto dashboard (OJS) and usable from any plain JS page.
 * ========================================================================== */

// d3 category-20 palette (label fallback; DietView colours come from the manifest).
export const DV_D3 = ["#1f77b4","#aec7e8","#ff7f0e","#ffbb78","#2ca02c","#98df8a",
  "#d62728","#ff9896","#9467bd","#c5b0d5","#8c564b","#c49c94","#e377c2",
  "#f7b6d2","#7f7f7f","#c7c7c7","#bcbd22","#dbdb8d","#17becf","#9edae5"];
export const NA_COLOR = "#ffffff";
export const GAP_COLOR = "#d9d9d9";

/** DietView lineage-gap label, e.g. "Polychaeta (no order)" (dv_prepare(gaps = "label")).
 *  Same pattern as DietView's internal .dv_is_gap(). */
export const isGap = (v) => typeof v === "string" && /^(.+ )?\(no [a-z_]+\)$/.test(v);

export const fillNA = (v) =>
  (v === null || v === undefined || v === "" || v === "NA") ? "NA" : String(v);
export const pctFmt = (x) =>
  (x === null || x === undefined || isNaN(x)) ? "n/a" : x.toFixed(1) + "%";

/** Decode a compact columnar predator payload {fields, rows} to array of objects. */
export function decodeRows(payload) {
  const f = payload.fields;
  return payload.rows.map(r => { const o = {}; f.forEach((name, i) => o[name] = r[i]); return o; });
}

/** Stable label -> colour map for a record set (NA always white). */
export function buildPaletteFromLabels(labels) {
  const set = new Set(labels); set.delete("NA");
  const pal = {}; let i = 0;
  [...set].sort().forEach(l => { pal[l] = DV_D3[i % DV_D3.length]; i++; });
  // "NA_<subrank>" tokens (rank missing but a sub-rank was present) read as a
  // partial unknown: a light grey, distinct from real taxa and from pure NA.
  [...set].forEach(l => { if (l.indexOf("NA_") === 0 || isGap(l)) pal[l] = GAP_COLOR; });
  pal["NA"] = NA_COLOR;
  return pal;
}

export function buildPalette(records, ranks) {
  const labels = [];
  for (const rec of records) for (const r of ranks) labels.push(fillNA(rec[r]));
  return buildPaletteFromLabels(labels);
}

export const countStomachs = (records) => new Set(records.map(r => r.stomach)).size;

/** Distinct, non-NA levels of a covariate present in the records (sorted). */
export function levelsOf(records, cv) {
  const s = new Set(records.map(r => fillNA(r[cv])));
  return [...s].filter(v => v !== "NA").sort();
}

/**
 * Build the multi-rank tree with within-rank importance.
 * Returns an array of node objects: {id,label,parent,rank,occ,w,item,pctOcc,pctW}.
 */
export function buildTree(records, ranks) {
  const R = ranks.length;
  const levels = Array.from({ length: R }, () => new Map());
  for (const rec of records) {
    const vals = ranks.map(r => fillNA(rec[r]));
    const fullKey = vals.join("|");
    const w = (+rec.weight) || 0;
    const c = (+rec.count) || 0;               // number of prey individuals (optional)
    for (let i = 0; i < R; i++) {
      const id = vals.slice(0, i + 1).join("|");
      const parent = i === 0 ? "" : vals.slice(0, i).join("|");
      let m = levels[i].get(id);
      if (!m) { m = { id, label: vals[i], parent, rank: i, occ: 0, w: 0, num: 0, leaves: new Set() }; levels[i].set(id, m); }
      m.occ += 1; m.w += w; m.num += c; m.leaves.add(fullKey);
    }
  }
  const nodes = [];
  for (let i = 0; i < R; i++) {
    let dOcc = 0, dW = 0, dNum = 0;
    for (const m of levels[i].values()) { dOcc += m.occ; dW += m.w; dNum += m.num; }
    for (const m of levels[i].values()) {
      m.item = m.leaves.size;
      m.pctOcc = dOcc > 0 ? 100 * m.occ / dOcc : null;
      m.pctW   = dW  > 0 ? 100 * m.w  / dW  : null;
      m.pctNum = dNum > 0 ? 100 * m.num / dNum : null;
      nodes.push(m);
    }
  }
  return nodes;
}

/**
 * Turn a record set into Plotly-sunburst arrays for a given currency mode.
 * mode: "count" | "occurrence" | "weight".
 */
export function sunburstData(records, ranks, rankLabels, palette, mode, labelOf = (x) => x) {
  const nodes = buildTree(records, ranks);
  const ids = [], labels = [], parents = [], values = [], colors = [], text = [];
  for (const n of nodes) {
    const disp = labelOf(n.label);                       // display label (e.g. French), id stays scientific
    // NA wedges keep their hover text but carry no label (as in DietView 0.1.0)
    ids.push(n.id); labels.push(n.label === "NA" ? " " : disp); parents.push(n.parent);
    // id-keyed colours (DietView dv_palette_tree) first, then label-keyed ones
    colors.push(palette[n.id] || palette[n.label] || "#cccccc");
    const rk = rankLabels[n.rank];
    if (mode === "count") {
      values.push(n.item);
      text.push(`<b>Rank:</b> ${rk}<br><b>Taxon:</b> ${disp}<br><b>Distinct items:</b> ${n.item}`);
    } else if (mode === "occurrence") {
      values.push(n.occ);
      text.push(`<b>Rank:</b> ${rk}<br><b>Taxon:</b> ${disp}<br><b>Occurrences:</b> ${n.occ}<br><b>Share within rank:</b> ${pctFmt(n.pctOcc)}`);
    } else if (mode === "number") {
      values.push(n.num);
      text.push(`<b>Rank:</b> ${rk}<br><b>Taxon:</b> ${disp}<br><b>Number of prey:</b> ${n.num}<br><b>Share within rank:</b> ${pctFmt(n.pctNum)}`);
    } else {
      values.push(n.w);
      text.push(`<b>Rank:</b> ${rk}<br><b>Taxon:</b> ${disp}<br><b>Weight:</b> ${n.w.toFixed(1)}<br><b>Share within rank:</b> ${pctFmt(n.pctW)}`);
    }
  }
  return { ids, labels, parents, values, colors, text };
}

/** A ready-to-use Plotly trace object for a sunburst. */
export function sunburstTrace(records, ranks, rankLabels, palette, mode, labelOf) {
  const d = sunburstData(records, ranks, rankLabels, palette, mode, labelOf);
  return {
    type: "sunburst", ids: d.ids, labels: d.labels, parents: d.parents,
    values: d.values, branchvalues: "total", sort: false, rotation: 90,
    textinfo: "label", text: d.text, hovertemplate: "%{text}<extra></extra>",
    marker: { colors: d.colors, line: { width: 0.5, color: "#fff" } }
  };
}

/** Within-rank importance rows for one rank label, sorted by % occurrence. */
export function rankTable(records, ranks, rankLabels, rankLabel, labelOf = (x) => x) {
  const idx = rankLabels.indexOf(rankLabel);
  const nodes = buildTree(records, ranks).filter(n => n.rank === idx);
  // Aggregate by taxon LABEL, not by tree path: at a given rank the same label
  // (above all "NA" — unidentified under different parents) must be a single
  // row. Within-rank %s share one denominator, so summing them is exact.
  const by = new Map();
  for (const n of nodes) {
    let m = by.get(n.label);
    if (!m) { m = { taxon: n.label, taxonDisp: labelOf(n.label), items: 0, occ: 0,
      weight: 0, number: 0, pOcc: 0, pW: 0, pNum: 0, aOcc: false, aW: false, aNum: false }; by.set(n.label, m); }
    m.items += n.item; m.occ += n.occ; m.weight += n.w; m.number += n.num;
    if (n.pctOcc != null) { m.pOcc += n.pctOcc; m.aOcc = true; }
    if (n.pctW   != null) { m.pW   += n.pctW;   m.aW   = true; }
    if (n.pctNum != null) { m.pNum += n.pctNum; m.aNum = true; }
  }
  const rows = [...by.values()].map(m => ({
    taxon: m.taxon, taxonDisp: m.taxonDisp, items: m.items, occ: m.occ,
    pctOcc: m.aOcc ? m.pOcc : null, weight: m.weight, pctW: m.aW ? m.pW : null,
    number: m.number, pctNum: m.aNum ? m.pNum : null
  }));
  rows.sort((a, b) => (b.pctOcc || 0) - (a.pctOcc || 0));
  return rows;
}

/* ---- digestion diagnostic (port of dv_digestion_diagnostic) --------------- */

/** Index of the finest resolved (non-NA) rank for a record, or -1 if unresolved. */
export function finestRankIndex(rec, ranks) {
  let idx = -1;
  // a lineage-gap label is not an identification (as in dv_digestion_diagnostic)
  for (let i = 0; i < ranks.length; i++) { const v = fillNA(rec[ranks[i]]); if (v !== "NA" && !isGap(v)) idx = i; }
  return idx;
}

/**
 * Identification resolution vs digestion level.
 * For each digestion level, the share of records (and weight) whose FINEST
 * resolved rank is Kingdom, Phylum, ..., Species, or "Unresolved".
 * Returns { levels, cats, data:[{level,n,w,byRank:[{cat,n,w,pRec,pW}]}] }.
 */
export function digestionDiagnostic(records, ranks, rankLabels) {
  const cats = [...rankLabels, "Unresolved"];
  const map = new Map();
  for (const rec of records) {
    const dg = fillNA(rec.digestion);
    const fi = finestRankIndex(rec, ranks);
    const cat = fi < 0 ? "Unresolved" : rankLabels[fi];
    const w = (+rec.weight) || 0;
    if (!map.has(dg)) map.set(dg, { level: dg, n: 0, w: 0, by: new Map() });
    const m = map.get(dg); m.n += 1; m.w += w;
    if (!m.by.has(cat)) m.by.set(cat, { n: 0, w: 0 });
    const b = m.by.get(cat); b.n += 1; b.w += w;
  }
  const levels = [...map.keys()].sort();
  const data = levels.map(l => {
    const m = map.get(l);
    return {
      level: l, n: m.n, w: m.w,
      byRank: cats.map(c => {
        const b = m.by.get(c) || { n: 0, w: 0 };
        return { cat: c, n: b.n, w: b.w, pRec: m.n > 0 ? 100 * b.n / m.n : 0, pW: m.w > 0 ? 100 * b.w / m.w : 0 };
      })
    };
  });
  return { levels, cats, data };
}

/** Palette for finest-rank categories (coarse -> fine gradient; Unresolved grey). */
export const RANK_RAMP = ["#c6dbef","#9ecae1","#6baed6","#4292c6","#2171b5","#08519c","#08306b","#999999"];
