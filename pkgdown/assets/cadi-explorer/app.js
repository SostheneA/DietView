/* DietView explorer: zero-CDN, bilingual, with digestion diagnostic, exports,
   ID cards and shareable URLs. Same engine as the Quarto version. */
import * as dv from "./dietview.js";
import { renderLearn } from "./learn.js";

/* ---------- i18n ---------------------------------------------------------- */
const STR = {
  en: {
    about:"About", tabDiet:"Diet", tabDigestion:"Digestion bias",
    predator:"Predator", currency:"Currency", mCount:"Distinct items",
    mOcc:"Occurrence %", mWeight:"Weight %", facet:"Facet by covariate",
    cross:"Cross with (2nd covariate)", rank:"Importance table rank",
    none:"(none)", aggregated:"aggregated", records:"records", stomachs:"stomachs",
    hint:"Each percentage is a taxon's share within its own rank. The white NA segment (unidentified prey) stays visible, so every rank adds up to 100%. Grey '(no rank)' segments are lineage gaps: WoRMS gives no taxon at that rank, so DietView labels the gap instead of calling the prey unidentified.",
    importance:"Within-rank importance", taxon:"Taxon", distinct:"Distinct items",
    occurrences:"Occurrences", pctOcc:"% occ (rank)", weightCol:"Weight", pctW:"% weight (rank)",
    downloadCSV:"Download CSV", noRecords:"no records", loading:"Loading…",
    dataError:"The data could not load. Run Rscript build.R, then serve public/ over HTTP (python3 -m http.server -d public 8000).",
    dgCurrency:"Diagnostic currency", dgRecords:"% of records", dgWeight:"% of weight",
    dgFacet:"Split by covariate",
    tabFood:"Food web", fwRankL:"Web rank", fwModeL:"Link value",
    fwHeatmap:"Predator × prey matrix", fwNetwork:"Bipartite food web",
    fwEdgeCSV:"Download edge list (CSV)", fwThreshL:"Hide network links below",
    fwFigL:"Figure type", figHeatmap:"Heatmap", figSankey:"Sankey", figForce:"Network (force)",
    figBipartite:"Bipartite", figCircular:"Circular", figBubble:"Bubble matrix",
    fwTopNL:"Top predators", fwAll:"All", fwCovL:"Split by covariate", fwLevelL:"Level",
    fwAxPred:"Predator", fwAxPrey:"Prey taxon", fwSankeyPred:"Predators", fwSankeyPrey:"Prey",
    fwHint:"Rows are predators, columns are prey taxa at the chosen rank. The heatmap shows each predator's within-rank share; the network and CSV give the raw link value. Unidentified prey (NA) are left out of the web.",
    dgHint:"For each digestion level, this shows the share of prey whose finest identified rank runs from Kingdom down to Species, plus an Unresolved group. As digestion advances, that resolution moves toward the coarser ranks. That shift is the identification bias, shown directly.",
    digLevel:"Digestion", unresolved:"Unresolved",
    mNumber:"Number %", numberCol:"Number", pctNum:"% number (rank)", allPredators:"(all predators)",
    tabHome:"Home", sourceLabel:"Data source", statPredators:"Predators", statStomachs:"Stomachs",
    statRecords:"Prey records", statPeriods:"Regions", tabLearn:"Learn DietView", rCode:"Reproduce this view in R", copy:"Copy", copied:"Copied", speciesTitle:"The predators",
    searchPh:"Search species…", sortDefault:"Sort: default", sortAZ:"Sort: A to Z", sortZA:"Sort: Z to A",
    cardStomachs:"stomachs", cardLength:"Length", cardTotal:"Total",
    aboutTitle:"About DietView", aboutIntro:"An interactive, taxonomically complete view of predator diet. Prey are rolled up across ranks, and importance is shown as the share within each rank.",
    aboutRead:"How to read", aboutReadBody:"Pick a predator and a currency (distinct items, occurrence, or weight). Compose one or two covariates to stratify. Percentages are within each rank, and the white NA segment (unidentified prey) stays visible, so every rank adds up to 100%.",
    aboutDig:"Digestion bias", aboutDigBody:"The Digestion tab shows how identification resolution drops off as digestion advances, so the bias is on display instead of hidden.",
    aboutData:"Data", aboutDataBody:"Only the selected predator's compact JSON is loaded, so the site stays fast."
  },
  fr: {
    about:"À propos", tabDiet:"Régime", tabDigestion:"Biais de digestion",
    predator:"Prédateur", currency:"Monnaie", mCount:"Items distincts",
    mOcc:"Occurrence %", mWeight:"Poids %", facet:"Stratifier par covariable",
    cross:"Croiser avec (2e covariable)", rank:"Rang du tableau d'importance",
    none:"(aucune)", aggregated:"agrégé", records:"enregistrements", stomachs:"estomacs",
    hint:"Chaque pourcentage est la part d'un taxon au sein de son propre rang. Le segment blanc NA (proies non identifiées) reste visible, donc chaque rang totalise 100 %. Les segments gris « (no rang) » sont des trous de lignée : WoRMS ne donne aucun taxon à ce rang, et DietView étiquette le trou au lieu de déclarer la proie non identifiée.",
    importance:"Importance intra-rang", taxon:"Taxon", distinct:"Items distincts",
    occurrences:"Occurrences", pctOcc:"% occ (rang)", weightCol:"Poids", pctW:"% poids (rang)",
    downloadCSV:"Télécharger CSV", noRecords:"aucun enregistrement", loading:"Chargement…",
    dataError:"Les données n'ont pas pu se charger. Lancez Rscript build.R, puis servez public/ en HTTP (python3 -m http.server -d public 8000).",
    dgCurrency:"Monnaie du diagnostic", dgRecords:"% des enregistrements", dgWeight:"% du poids",
    dgFacet:"Séparer par covariable",
    tabFood:"Toile alimentaire", fwRankL:"Rang de la toile", fwModeL:"Valeur des liens",
    fwHeatmap:"Matrice prédateur × proie", fwNetwork:"Toile alimentaire bipartite",
    fwEdgeCSV:"Télécharger la liste d'arêtes (CSV)", fwThreshL:"Masquer les liens sous",
    fwFigL:"Type de figure", figHeatmap:"Heatmap", figSankey:"Sankey", figForce:"Réseau (force)",
    figBipartite:"Bipartite", figCircular:"Circulaire", figBubble:"Bulles",
    fwTopNL:"Top prédateurs", fwAll:"Tous", fwCovL:"Séparer par covariable", fwLevelL:"Niveau",
    fwAxPred:"Prédateur", fwAxPrey:"Taxon-proie", fwSankeyPred:"Prédateurs", fwSankeyPrey:"Proies",
    fwHint:"Les lignes sont les prédateurs, les colonnes les taxons de proies au rang choisi. La heatmap montre la part intra-rang de chaque prédateur ; le réseau et le CSV donnent la valeur brute du lien. Les proies non identifiées (NA) sont exclues de la toile.",
    dgHint:"Pour chaque niveau de digestion, on voit la part des proies dont le rang le plus fin identifié va du Règne jusqu'à l'Espèce, plus un groupe Non résolu. À mesure que la digestion progresse, la résolution se déplace vers les rangs grossiers. Ce déplacement est le biais d'identification, montré directement.",
    digLevel:"Digestion", unresolved:"Non résolu",
    mNumber:"Nombre %", numberCol:"Nombre", pctNum:"% nombre (rang)", allPredators:"(tous les prédateurs)",
    tabHome:"Accueil", sourceLabel:"Source des données", statPredators:"Prédateurs", statStomachs:"Estomacs",
    statRecords:"Enreg. de proies", statPeriods:"Régions", tabLearn:"Apprendre DietView", rCode:"Reproduire cette vue dans R", copy:"Copier", copied:"Copié", speciesTitle:"Les prédateurs",
    searchPh:"Rechercher une espèce…", sortDefault:"Tri : défaut", sortAZ:"Tri : A à Z", sortZA:"Tri : Z à A",
    cardStomachs:"estomacs", cardLength:"Taille", cardTotal:"Total",
    aboutTitle:"À propos de DietView", aboutIntro:"Une vue interactive et taxonomiquement complète du régime alimentaire. Les proies sont agrégées par rang, et l'importance est la part au sein de chaque rang.",
    aboutRead:"Comment lire", aboutReadBody:"Choisissez un prédateur et une monnaie (items distincts, occurrence ou poids). Composez une ou deux covariables. Les pourcentages sont intra-rang, et le segment blanc NA reste visible, donc chaque rang totalise 100 %.",
    aboutDig:"Biais de digestion", aboutDigBody:"L'onglet Digestion montre comment la résolution d'identification se dégrade quand la digestion progresse, de sorte que le biais est visible plutôt que caché.",
    aboutData:"Données", aboutDataBody:"Seul le JSON compact du prédateur choisi est chargé, donc le site reste rapide. "
  }
};
const state = { manifest:null, records:[], palette:{}, name:"", meta:null, lang:"en", view:"diet" };
const $ = (id) => document.getElementById(id);
const t = (k) => (STR[state.lang] && STR[state.lang][k]) || STR.en[k] || k;
// Display a taxon label: French vernacular in FR mode when we have one, else the
// scientific name. IDs and computations always stay on the scientific name.
const dispLabel = (s) => (state.lang === "fr" && state.frLabels && state.frLabels[s]) ? state.frLabels[s] : s;
const mode = () => document.querySelector('input[name="mode"]:checked').value;

/* ---------- boot ---------------------------------------------------------- */
async function boot() {
  try {
    const m = await (await fetch("data/manifest.json")).json();
    state.manifest = m;
    state.frLabels = m.fr_labels || {};
    if (m.strings) for (const lg of Object.keys(m.strings)) Object.assign(STR[lg] || (STR[lg] = {}), m.strings[lg]);
    $("appTitle").textContent = m.title || "DietView";
    document.title = m.title || "DietView";

    const rk = $("rank"); rk.innerHTML = "";
    m.rank_labels.forEach(l => { const o = document.createElement("option"); o.value = l; o.textContent = l; rk.appendChild(o); });
    rk.value = m.rank_labels[Math.min(2, m.rank_labels.length - 1)];

    if (!m.has_digestion) $("digestionTab").hidden = true;
    if (m.has_count) $("modeNumberLabel").hidden = false;   // enable the Number currency

    const fw = $("fwRank");
    if (fw) {
      fw.innerHTML = "";
      m.rank_labels.forEach(l => { const o = document.createElement("option"); o.value = l; o.textContent = l; fw.appendChild(o); });
      fw.value = m.rank_labels.includes("Class") ? "Class" : m.rank_labels[Math.min(2, m.rank_labels.length - 1)];
    }
    if (m.has_count && $("fwNumberLabel")) $("fwNumberLabel").hidden = false;

    // events
    $("predator").addEventListener("change", () => { selectPredator($("predator").value); });
    ["facet","cross","rank"].forEach(id => $(id).addEventListener("change", () => { render(); updateHash(); }));
    document.querySelectorAll('input[name="mode"]').forEach(r => r.addEventListener("change", () => { render(); updateHash(); }));
    document.querySelectorAll('input[name="dgmode"]').forEach(r => r.addEventListener("change", () => { renderDigestion(); renderRCode(); updateHash(); }));
    $("dgFacet").addEventListener("change", () => { renderDigestion(); renderRCode(); updateHash(); });
    populateFwFig();
    if ($("fwFig")) $("fwFig").addEventListener("change", () => { renderFoodweb(); updateHash(); });
    if ($("fwRank")) $("fwRank").addEventListener("change", () => { renderFoodweb(); updateHash(); });
    if ($("fwThresh")) $("fwThresh").addEventListener("change", () => { renderFoodweb(); updateHash(); });
    if ($("fwTopN")) $("fwTopN").addEventListener("change", () => { renderFoodweb(); updateHash(); });
    if ($("fwCov")) $("fwCov").addEventListener("change", () => { renderFoodweb(); updateHash(); });
    if ($("fwLevel")) $("fwLevel").addEventListener("change", () => { renderFoodweb(); updateHash(); });
    document.querySelectorAll('input[name="fwmode"]').forEach(r => r.addEventListener("change", () => { renderFoodweb(); updateHash(); }));
    document.querySelectorAll(".tab").forEach(b => b.addEventListener("click", () => switchView(b.dataset.view)));
    $("lang").addEventListener("change", () => { state.lang = $("lang").value; applyI18n(); render(); updateHash(); });

    const h = readHash();
    state.lang = h.l && STR[h.l] ? h.l : "en"; $("lang").value = state.lang;
    populatePredators();
    // Default to a single predator (not "(all predators)") so the first load
    // fetches one compact file, not all of them.
    if (h.p && (h.p === "__all" || m.predators.some(p => p.slug === h.p))) $("predator").value = h.p;
    else $("predator").value = m.predators[0].slug;
    if (h.m) { const r = document.querySelector(`input[name="mode"][value="${h.m}"]`); if (r) r.checked = true; }
    if (h.r && m.rank_labels.includes(h.r)) rk.value = h.r;
    applyI18n();
    await selectPredator($("predator").value || m.predators[0].slug);
    if (h.f) $("facet").value = h.f;
    if (h.x) $("cross").value = h.x;
    if (h.df && $("dgFacet")) $("dgFacet").value = h.df;
    if (h.fk && m.rank_labels.includes(h.fk) && $("fwRank")) $("fwRank").value = h.fk;
    if (h.fm) { const r = document.querySelector(`input[name="fwmode"][value="${h.fm}"]`); if (r) r.checked = true; }
    if (h.ft && $("fwThresh")) $("fwThresh").value = h.ft;
    if (h.fg && $("fwFig")) $("fwFig").value = h.fg;
    if (h.fn && $("fwTopN")) $("fwTopN").value = h.fn;
    if (h.fc) state.fwInit = { cov: h.fc, level: h.fl || "" };   // applied once menus are built
    let initView = "home";
    if (h.v === "diet") initView = "diet";
    else if (h.v === "digestion" && m.has_digestion) initView = "digestion";
    else if (h.v === "foodweb") initView = "foodweb";
    else if (h.v === "learn") initView = "learn";
    switchView(initView);
  } catch (e) { setStatus(t("dataError")); console.error(e); }
}

function populatePredators() {
  const sel = $("predator"); const cur = sel.value; sel.innerHTML = "";
  const all = document.createElement("option"); all.value = "__all"; all.textContent = t("allPredators"); sel.appendChild(all);
  state.manifest.predators.forEach(p => {
    const o = document.createElement("option"); o.value = p.slug;
    const nm = (state.lang === "fr" && p.name_fr) ? p.name_fr : p.name;
    o.textContent = `${nm} (n=${p.n_stomachs})`; sel.appendChild(o);
  });
  if (cur) sel.value = cur;
}

/* ---------- data selection ------------------------------------------------ */
async function selectPredator(slug) {
  setStatus(t("loading"));
  let meta, covs, name;
  if (slug === "__all") {
    const all = [];
    for (const p of state.manifest.predators) {
      const pay = await (await fetch(`data/predators/${p.slug}.json`)).json();
      dv.decodeRows(pay).forEach(o => all.push(o));
    }
    state.records = all;
    name = t("allPredators");
    meta = { slug:"__all",
      has_weight: state.manifest.predators.some(p => p.has_weight),
      has_count: state.manifest.has_count, has_digestion: state.manifest.has_digestion };
    const mc = state.manifest.covariates;             // single covariate can arrive unboxed to a scalar
    covs = Array.isArray(mc) ? mc : (mc ? [mc] : []);
  } else {
    meta = state.manifest.predators.find(p => p.slug === slug);
    const pay = await (await fetch(`data/predators/${slug}.json`)).json();
    state.records = dv.decodeRows(pay);
    name = (state.lang === "fr" && meta.name_fr) ? meta.name_fr : pay.name;
    covs = Object.keys(meta.covariates || {});
  }
  state.meta = meta;
  state.name = name;
  // DietView's dv_palette() colours (one per taxon label), over the label fallback
  state.palette = Object.assign(dv.buildPalette(state.records, state.manifest.ranks), state.manifest.palette || {});
  ["facet","cross","dgFacet"].forEach(id => {
    const s = $(id); if (!s) return; const prev = s.value; s.innerHTML = "";
    const none = document.createElement("option"); none.value = "__none"; none.textContent = t("none"); s.appendChild(none);
    covs.forEach(cv => { const o = document.createElement("option"); o.value = cv; o.textContent = cv; s.appendChild(o); });
    s.value = [...s.options].some(o => o.value === prev) ? prev : "__none";
  });

  // weight currency only if this predator has weights
  const wr = document.querySelector('input[name="mode"][value="weight"]');
  wr.disabled = !meta.has_weight;
  if (!meta.has_weight && wr.checked) { document.querySelector('input[name="mode"][value="occurrence"]').checked = true; }

  buildIdCard();
  setStatus(`${state.name}: ${state.records.length} ${t("records")}, ${dv.countStomachs(state.records)} ${t("stomachs")}`);
  render(); updateHash();
}

function buildIdCard() {
  const m = state.meta, box = $("idcard");
  if (!m) { box.hidden = true; box.innerHTML = ""; return; }
  const desc = (state.lang === "fr" && m.desc_fr) ? m.desc_fr : m.desc;
  if (!m.photo && !desc) { box.hidden = true; box.innerHTML = ""; return; }
  const nm = (state.lang === "fr" && m.name_fr) ? m.name_fr : m.name;
  box.innerHTML =
    (m.photo ? `<img src="${m.photo}" alt="${nm}">` : "") +
    `<div><p class="id-name">${nm}</p>` +
    (m.latin ? `<p class="id-latin">${m.latin}</p>` : "") +
    (desc ? `<p class="id-desc">${desc}</p>` : "") +
    (m.credit ? `<p class="id-credit">${m.credit}</p>` : "") + `</div>`;
  box.hidden = false;
}

/* ---------- views --------------------------------------------------------- */
function switchView(view) {
  state.view = view;
  document.querySelectorAll(".tab").forEach(b => b.classList.toggle("active", b.dataset.view === view));
  const home = view === "home", diet = view === "diet", dig = view === "digestion", food = view === "foodweb", learn = view === "learn";
  document.querySelector(".layout").classList.toggle("no-sidebar", home || learn);
  document.querySelector(".sidebar").hidden = home || learn;
  $("home").hidden = !home;
  $("learn").hidden = !learn;
  document.querySelectorAll(".diet-only").forEach(el => el.hidden = !diet);
  document.querySelectorAll(".digestion-only").forEach(el => el.hidden = !dig);
  document.querySelectorAll(".foodweb-only").forEach(el => el.hidden = !food);
  if ($("predCtl")) $("predCtl").hidden = food;   // predator picker is not used in the food web
  if (!diet) $("idcard").hidden = true;
  $("plots").hidden = !diet; $("tableWrap").hidden = !diet; $("digestion").hidden = !dig;
  if ($("foodweb")) $("foodweb").hidden = !food;
  $("rcode").hidden = !(diet || dig || food);
  render(); updateHash();
}

function render() {
  if (state.view === "home") renderHome();
  else if (state.view === "learn") renderLearn($("learn"), learnCtx());
  else if (state.view === "digestion") renderDigestion();
  else if (state.view === "foodweb") renderFoodweb();
  else renderDiet();
  renderRCode();
}

function learnCtx() {
  return { manifest: state.manifest, lang: state.lang, dv,
    fetchJSON: async (u) => (await fetch(u)).json(),
    loadFoodweb, go: (view, opts) => goTo(view, opts) };
}

// Jump to a view with some controls preset (used by the Learn tab links).
async function goTo(view, o = {}) {
  if (o.p && o.p !== $("predator").value) { $("predator").value = o.p; await selectPredator(o.p); }
  if (o.m) { const r = document.querySelector(`input[name="mode"][value="${o.m}"]`); if (r) r.checked = true; }
  if (o.f) $("facet").value = o.f;
  if (o.x) $("cross").value = o.x;
  if (o.r) $("rank").value = o.r;
  if (o.df) $("dgFacet").value = o.df;
  if (o.fk) $("fwRank").value = o.fk;
  if (o.fg) $("fwFig").value = o.fg;
  if (o.fm) { const r = document.querySelector(`input[name="fwmode"][value="${o.fm}"]`); if (r) r.checked = true; }
  switchView(view);
  window.scrollTo({ top: 0, behavior: "smooth" });
}

/* ---------- "Reproduce in R": the DietView calls behind the current view ---- */
const Q = (x) => JSON.stringify(String(x));
function rSnippet() {
  const slug = $("predator").value, all = slug === "__all";
  const pname = all ? null : state.meta && state.meta.name;
  const head = [
    "library(DietView)",
    state.manifest.prep_note || "# `prep`: see the article for the cleaning and dv_prepare() steps.",
    "sub <- prep"];
  if (!all) head.push(`sub$data <- subset(prep$data, predator_common == ${Q(pname)})`);
  if (state.view === "diet") {
    const md = mode(), facet = $("facet").value, cross = $("cross").value, rank = $("rank").value.toLowerCase();
    const cur = md === "number" ? `"numbers"` : `"records"`;
    const sbMode = md === "weight" ? "weight" : md === "count" ? "count" : "occurrence";
    const L = [...head, "pal <- dv_palette(sort(unique(dv_tree(prep)$label)))   # one flat colour per taxon"];
    const crossed = cross !== "__none" && cross !== facet;
    if (facet === "__none") {
      L.push(`tree <- dv_tree(sub, currency = ${cur})`);
      L.push(`dv_sunburst(tree, mode = "${sbMode}", colors = pal)`);
    } else {
      const by = crossed ? `list(sub$data$${facet}, sub$data$${cross})` : `sub$data$${facet}`;
      L.push(`# one sunburst per level of ${facet}${crossed ? " x " + cross : ""}`);
      L.push(`panels <- lapply(split(sub$data, ${by}, drop = TRUE), function(d) {`);
      L.push(`  s <- sub; s$data <- d`);
      L.push(`  dv_sunburst(dv_tree(s, currency = ${cur}), mode = "${sbMode}", colors = pal)`);
      L.push(`})`);
      L.push(`tree <- dv_tree(sub, currency = ${cur})`);
    }
    L.push(`dv_rank_table(tree, "${rank}")   # the importance table (one row per node)`);
    if (md === "number") L.push(`# with currency = "numbers", value_occ and pct_occ count prey individuals (Number %)`);
    return L.join("\n");
  }
  if (state.view === "digestion") {
    const f = $("dgFacet").value;
    return [...head, f === "__none" ? "dv_digestion_diagnostic(sub)" : `dv_digestion_diagnostic(sub, by = "${f}")`,
      "# p_records / p_weight: share of records (weight) whose finest identified rank is",
      "# Kingdom ... Species, per digestion stage. Lineage gaps do not count as identified."].join("\n");
  }
  if (state.view === "foodweb") {
    const rank = ($("fwRank").value || "class").toLowerCase(), cov = $("fwCov").value, lv = $("fwLevel").value;
    const L = ["library(DietView)", (state.manifest.prep_note || "# `prep`: see the article for the cleaning and dv_prepare() steps."), "d <- prep$data"];
    if (cov && cov !== "__none" && lv) L.push(`d <- subset(d, ${cov} == ${Q(lv)})`);
    L.push(`web <- do.call(rbind, lapply(split(d, d$predator_common), function(x) {`,
      `  tb <- dv_rank_table(dv_build_tree(x, prep$ranks, weight_col = "prey_weight_g"), "${rank}")`,
      `  tb <- aggregate(cbind(value_item, value_occ, pct_occ, value_w, pct_w) ~ label, tb, sum,`,
      `                  na.action = na.pass)          # one row per prey label`,
      `  data.frame(predator = x$predator_common[1], tb[tb$label != "NA", ])`,
      `}))`,
      `head(web[order(-web$pct_occ), ])   # predator x prey links, as in the figure`);
    return L.join("\n");
  }
  return "";
}
function renderRCode() {
  const box = $("rcode"); if (!box || box.hidden) return;
  const code = rSnippet();
  box.innerHTML = `<details${state.rOpen ? " open" : ""}><summary>${t("rCode")}</summary>
    <div class="code-wrap"><button class="btn copy-btn" type="button">${t("copy")}</button><pre><code>${esc(code)}</code></pre></div></details>`;
  box.querySelector("details").addEventListener("toggle", (e) => { state.rOpen = e.target.open; });
  box.querySelector(".copy-btn").addEventListener("click", async (e) => {
    try { await navigator.clipboard.writeText(code); e.target.textContent = t("copied"); } catch (_) {}
  });
}
const esc = (s) => String(s).replace(/[&<>]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" })[c]);


const pconf = (slug) => ({ displaylogo:false, responsive:true,
  modeBarButtonsToRemove:["sendDataToCloud","lasso2d","select2d","autoScale2d"],
  toImageButtonOptions:{ format:"png", filename:`dietview_${slug||"plot"}`, scale:2 } });

function drawInto(parent, recs, caption, kind) {
  const wrap = document.createElement("div");
  wrap.className = "plot-card " + (kind === "full" ? "plot-full" : "plot-cell");
  const cap = document.createElement("div"); cap.className = "plot-cap"; cap.textContent = caption;
  const area = document.createElement("div"); area.className = "plot-area";
  wrap.appendChild(cap); wrap.appendChild(area); parent.appendChild(wrap);
  if (!recs.length) { area.innerHTML = `<div class="empty">${t("noRecords")}</div>`; return; }
  const trace = dv.sunburstTrace(recs, state.manifest.ranks, state.manifest.rank_labels, state.palette, mode(), dispLabel);
  trace.marker.line = { width: 0.7, color: "#cfcfcf" };   // visible border, incl. white NA
  const h = kind === "full" ? 560 : 300;
  // Draw on the next frame so the card has its final measured width first.
  // Plotting immediately (before layout) makes Plotly fall back to its default
  // size, and in a dense cross grid the sunburst then overflows its cell.
  requestAnimationFrame(() => {
    if (!area.isConnected) return;
    Plotly.newPlot(area, [trace],
      { margin:{t:6,l:6,r:6,b:6}, height:h, showlegend:false, paper_bgcolor:"rgba(0,0,0,0)" },
      pconf(state.meta.slug));
  });
}

function grid(cols) { const g = document.createElement("div"); g.className = "plot-grid"; g.style.gridTemplateColumns = `repeat(${Math.max(1, cols)}, minmax(0,1fr))`; return g; }

function renderDiet() {
  buildIdCard();
  const host = $("plots"); host.innerHTML = "";
  const facet = $("facet").value, cross = $("cross").value;
  if (facet === "__none") {
    drawInto(host, state.records, `${state.name} (${t("aggregated")})`, "full");
  } else if (cross === "__none" || cross === facet) {
    const lv = dv.levelsOf(state.records, facet); const g = grid(Math.min(lv.length, 3)); host.appendChild(g);
    lv.forEach(l => { const sub = state.records.filter(r => dv.fillNA(r[facet]) === l); drawInto(g, sub, `${facet}: ${l} (n=${dv.countStomachs(sub)})`, "cell"); });
  } else {
    const inner = facet, outer = cross;
    dv.levelsOf(state.records, outer).forEach(o => {
      const ro = state.records.filter(r => dv.fillNA(r[outer]) === o);
      const block = document.createElement("div"); block.className = "cross-block";
      const h = document.createElement("h4"); h.textContent = `${outer}: ${o}`; block.appendChild(h);
      const il = dv.levelsOf(ro, inner); const g = grid(Math.min(il.length, 3)); block.appendChild(g);
      il.forEach(iv => { const sub = ro.filter(r => dv.fillNA(r[inner]) === iv); drawInto(g, sub, `${inner}: ${iv} (n=${dv.countStomachs(sub)})`, "cell"); });
      host.appendChild(block);
    });
  }
  renderTable();
}

function renderTable() {
  const rankLabel = $("rank").value;
  const hasCount = !!state.manifest.has_count;
  const rows = dv.rankTable(state.records, state.manifest.ranks, state.manifest.rank_labels, rankLabel, dispLabel);
  const numCols = (n) => hasCount ? `<td class="num">${n.number}</td><td class="num">${dv.pctFmt(n.pctNum)}</td>` : "";
  const numHead = hasCount ? `<th class="num">${t("numberCol")}</th><th class="num">${t("pctNum")}</th>` : "";
  const body = rows.map(n => `<tr class="${n.taxon === "NA" ? "na-row" : ""}"><td>${n.taxonDisp}</td><td class="num">${n.items}</td><td class="num">${n.occ}</td><td class="num">${dv.pctFmt(n.pctOcc)}</td>${numCols(n)}<td class="num">${n.weight.toFixed(1)}</td><td class="num">${dv.pctFmt(n.pctW)}</td></tr>`).join("");
  $("tableWrap").innerHTML =
    `<div class="table-head"><h3>${t("importance")}: ${rankLabel}</h3><button class="btn" id="csvBtn">${t("downloadCSV")}</button></div>` +
    `<table class="imp-table"><thead><tr><th>${t("taxon")}</th><th class="num">${t("distinct")}</th><th class="num">${t("occurrences")}</th><th class="num">${t("pctOcc")}</th>${numHead}<th class="num">${t("weightCol")}</th><th class="num">${t("pctW")}</th></tr></thead><tbody>${body}</tbody></table>`;
  $("csvBtn").addEventListener("click", () => downloadCSV(rankLabel, rows, hasCount));
}

function downloadCSV(rankLabel, rows, hasCount) {
  const head = ["taxon","distinct_items","occurrences","pct_occ_within_rank"]
    .concat(hasCount ? ["number","pct_number_within_rank"] : [])
    .concat(["weight","pct_weight_within_rank"]);
  const lines = [head.join(",")].concat(rows.map(n => [
    `"${String(n.taxon).replace(/"/g,'""')}"`, n.items, n.occ,
    n.pctOcc==null?"":n.pctOcc.toFixed(2)
  ].concat(hasCount ? [n.number, n.pctNum==null?"":n.pctNum.toFixed(2)] : [])
   .concat([n.weight.toFixed(2), n.pctW==null?"":n.pctW.toFixed(2)]).join(",")));
  const blob = new Blob([lines.join("\n")], { type: "text/csv;charset=utf-8" });
  const a = document.createElement("a"); a.href = URL.createObjectURL(blob);
  a.download = `dietview_${state.meta.slug}_${rankLabel}.csv`; a.click(); URL.revokeObjectURL(a.href);
}

function renderHome() {
  const m = state.manifest, fr = state.lang === "fr";
  const srcTxt = (fr && m.source_fr) ? m.source_fr : m.source;
  const ttl = (fr && m.title_fr) ? m.title_fr : (m.title || "DietView");
  $("appTitle").textContent = ttl; document.title = ttl;
  const src = srcTxt ? `<p class="src"><b>${t("sourceLabel")}:</b> ${srcTxt}</p>` : "";
  const tiles = `<div class="stat-tiles">
      <div class="stat-tile"><div class="num">${m.n_predators ?? m.predators.length}</div><div class="lab">${t("statPredators")}</div></div>
      <div class="stat-tile"><div class="num">${m.total_stomachs ?? "n/a"}</div><div class="lab">${t("statStomachs")}</div></div>
      <div class="stat-tile"><div class="num">${m.total_records ?? "n/a"}</div><div class="lab">${t("statRecords")}</div></div>
      <div class="stat-tile"><div class="num">${(m.period_levels || []).length || "n/a"}</div><div class="lab">${t("statPeriods")}</div></div>
    </div>`;

  const whatBody = fr
    ? `<p>DietView transforme les contenus stomacaux bruts en une vue interactive et taxonomiquement complète du régime de chaque prédateur. Les proies sont agrégées du Règne jusqu'à l'Espèce. L'importance de chaque taxon est sa part <b>au sein de son propre rang</b> : chaque anneau totalise 100 %, et les proies non identifiées restent une tranche blanche « NA » visible plutôt que d'être cachées.</p>`
    : `<p>DietView turns raw stomach-content records into an interactive, taxonomically complete picture of what each predator eats. Prey are rolled up from Kingdom down to Species. Each taxon's importance is its share <b>within its own rank</b>: every ring adds up to 100%, and unidentified prey stay as a visible white "NA" slice instead of being dropped.</p>`;

  const plotsBody = fr
    ? `<p>Chaque espèce ouvre un <b>sunburst</b> multi-rang. Le centre est le rang le plus grossier (Règne), et chaque anneau extérieur va vers un rang plus fin, jusqu'à l'Espèce. La taille des segments dépend de la monnaie choisie, et le survol montre la valeur exacte ainsi que le % intra-rang. Les couleurs restent stables par taxon.</p><p>La <b>Toile alimentaire</b> se lit comme une matrice : chaque ligne est un prédateur, chaque colonne un taxon-proie au rang choisi, l'intensité de couleur (heatmap) ou l'épaisseur des liens (réseau, sankey) donnant la force de chaque lien. Lignes et colonnes sont ordonnées pour rapprocher les régimes similaires.</p><p class="legend-note"><span class="na-chip"></span> = proies non identifiées (gardées visibles à chaque rang). <span class="na-chip" style="background:#d9d9d9"></span> = trou de lignée, par exemple « Polychaeta (no order) » : la proie est identifiée, mais WoRMS n'a aucun taxon à ce rang.</p>`
    : `<p>Each species opens a multi-rank <b>sunburst</b>. The centre is the coarsest rank (Kingdom), and each outer ring steps to a finer rank, up to Species. Segment size follows the chosen currency, and hovering shows the exact value along with the % within that rank. Colours stay stable per taxon.</p><p>The <b>Food web</b> reads as a matrix: each row is a predator, each column a prey taxon at the chosen rank, with colour intensity (heatmap) or link thickness (network, sankey) showing how strong each link is. Rows and columns are ordered so similar diets sit together.</p><p class="legend-note"><span class="na-chip"></span> = unidentified prey (kept visible at every rank). <span class="na-chip" style="background:#d9d9d9"></span> = lineage gap, e.g. "Polychaeta (no order)": the prey is identified, but WoRMS has no taxon at that rank.</p>`;

  const num = m.has_count ? (fr ? ", <b>nombre %</b>" : ", <b>number %</b>") : "";
  const panelsBody = fr
    ? `<ul>
        <li><b>Onglet Régime</b> : choisissez une monnaie parmi <b>items distincts</b>, <b>occurrence %</b>${num} et <b>poids %</b>. Stratifiez par une covariable (<i>facet</i>) ou croisez-en deux (<i>facet × croiser</i>, par exemple les classes de taille par période).</li>
        <li><b>Tableau intra-rang</b> : l'importance de chaque taxon à un rang choisi, avec export <b>CSV</b>. Chaque graphique s'exporte aussi en <b>PNG</b> (icône appareil photo).</li>
        ${m.has_digestion ? "<li><b>Onglet Biais de digestion</b> : comment la résolution d'identification se dégrade quand la digestion progresse, le biais rendu explicite, avec la possibilité de <b>séparer par covariable</b> en petits multiples.</li>" : ""}
        <li><b>Onglet Toile alimentaire</b> : un réseau prédateurs × proies sur tout le jeu de données, à explorer sous six formes (<b>heatmap</b>, <b>sankey</b>, <b>réseau</b>, <b>bipartite</b>, <b>circulaire</b>, <b>bulles</b>). Choisissez la valeur des liens (occurrence, poids, nombre ou items distincts), limitez-vous aux <b>top prédateurs</b>, masquez les liens faibles, et <b>séparez par covariable</b> pour filtrer la toile à un seul niveau (période, région, taille…). La liste d'arêtes s'exporte en <b>CSV</b>.</li>
        <li><b>(tous les prédateurs)</b> met tous les prédateurs en commun, et chaque espèce affiche une photo d'identification avec sa description.</li>
      </ul>`
    : `<ul>
        <li><b>Diet tab</b>: pick a currency among <b>distinct items</b>, <b>occurrence %</b>${num} and <b>weight %</b>. Stratify by one covariate (<i>facet</i>) or cross two (<i>facet × cross</i>, for example length bins by period).</li>
        <li><b>Within-rank table</b>: the importance of each taxon at a chosen rank, with a <b>CSV</b> export. Any plot also exports to <b>PNG</b> (camera icon).</li>
        ${m.has_digestion ? "<li><b>Digestion-bias tab</b>: how identification resolution degrades as digestion advances, with the bias made explicit and an option to <b>split by covariate</b> into small multiples.</li>" : ""}
        <li><b>Food web tab</b>: a predator × prey network across the whole dataset, explorable as six views (<b>heatmap</b>, <b>sankey</b>, <b>network</b>, <b>bipartite</b>, <b>circular</b>, <b>bubble</b>). Pick the link value (occurrence, weight, number or distinct items), narrow to the <b>top predators</b>, hide weak links, and <b>split by covariate</b> to filter the web to a single level (period, region, size…). The edge list exports to <b>CSV</b>.</li>
        <li><b>(all predators)</b> pools every predator together, and each species shows an ID photo with its description.</li>
      </ul>`;

  const to = fr ? "à" : "to";
  const lenTxt = (L) => (L && L.min != null) ? `${L.min} ${to} ${L.max} cm` : null;
  const grp = (title, n, L) => {
    const lt = lenTxt(L);
    return `<div class="sp-grp">
        <div class="sp-grp-h">${title}</div>
        <div class="sp-stat"><span>${t("statStomachs")}</span><b>${n}</b></div>
        ${lt ? `<div class="sp-stat"><span>${t("cardLength")}</span><b>${lt}</b></div>` : ""}
      </div>`;
  };
  const cards = m.predators.map(p => {
    const nm = (fr && p.name_fr) ? p.name_fr : p.name;
    const ph = p.photo ? `<img class="ph" src="${p.photo}" alt="${nm}">` : `<div class="ph-empty">🐟</div>`;
    let perGroups = "";
    if (p.period_stats && p.period_stats.length)
      perGroups = p.period_stats.map(ps => grp(ps.period, ps.n, ps.length)).join("");
    else if (p.periods)
      perGroups = Object.entries(p.periods).map(([k, v]) => grp(k, v, null)).join("");
    return `<div class="sp-card" data-slug="${p.slug}" data-name="${String(nm || "").toUpperCase()}">
        ${ph}
        <div class="body">
          <div class="nm">${nm}</div>
          ${p.latin ? `<div class="lt">${p.latin}</div>` : ""}
          <div class="sp-stats">
            ${grp(t("cardTotal"), p.n_stomachs, p.length)}
            ${perGroups}
          </div>
        </div></div>`;
  }).join("");

  $("home").innerHTML = `
    <div class="hero">
      <h1>${ttl}</h1>
      <p class="sub">${fr ? (m.intro_fr || "") : (m.intro_en || "")}</p>
      <p>${m.learn_url ? `<a class="btn" id="homeLearn" href="${m.learn_url}">${fr ? "Lire l'article" : "Read the article"}</a> ` : ""}<button class="btn" id="homeDiet" style="background:#64748b">${fr ? "Explorer un prédateur" : "Explore a predator"}</button></p>
      ${src}
    </div>
    ${tiles}
    <div class="home-section"><h2>${fr ? "Qu'est-ce que c'est ?" : "What is this?"}</h2>${whatBody}</div>
    <div class="home-section"><h2>${fr ? "Comment lire les graphiques" : "How to read the plots"}</h2>${plotsBody}</div>
    <div class="home-section"><h2>${fr ? "Les panneaux du tableau de bord" : "The dashboard panels"}</h2>${panelsBody}</div>
    <div class="home-section">
      <h2>${t("speciesTitle")} <span style="color:var(--muted);font-weight:400;font-size:.9rem">(${m.n_predators ?? m.predators.length})</span></h2>
      <div class="sp-controls">
        <input id="spSearch" type="text" placeholder="${t("searchPh")}">
        <select id="spSort"><option value="def">${t("sortDefault")}</option><option value="az">${t("sortAZ")}</option><option value="za">${t("sortZA")}</option></select>
      </div>
      <div id="spGallery" class="sp-gallery">${cards}</div>
    </div>`;

  $("homeDiet").addEventListener("click", () => switchView("diet"));
  $("home").querySelectorAll(".sp-card").forEach(c => c.addEventListener("click", async () => {
    const slug = c.getAttribute("data-slug");
    $("predator").value = slug;
    await selectPredator(slug);
    switchView("diet");
  }));
  $("spSearch").addEventListener("keyup", () => {
    const f = $("spSearch").value.toUpperCase();
    $("home").querySelectorAll(".sp-card").forEach(c => { c.style.display = c.getAttribute("data-name").indexOf(f) > -1 ? "" : "none"; });
  });
  $("spSort").addEventListener("change", () => {
    const g = $("spGallery"), cs = Array.from(g.children), v = $("spSort").value;
    if (v === "az" || v === "za") cs.sort((a, b) => { const A = a.getAttribute("data-name"), B = b.getAttribute("data-name"); return v === "az" ? A.localeCompare(B) : B.localeCompare(A); });
    else cs.sort((a, b) => m.predators.findIndex(p => p.slug === a.getAttribute("data-slug")) - m.predators.findIndex(p => p.slug === b.getAttribute("data-slug")));
    g.innerHTML = ""; cs.forEach(c => g.appendChild(c));
  });
}

function drawDigestionInto(parent, recs, caption, dgmode, height, showlegend) {
  const wrap = document.createElement("div"); wrap.className = "plot-card";
  if (caption) { const cap = document.createElement("div"); cap.className = "plot-cap"; cap.textContent = caption; wrap.appendChild(cap); }
  const area = document.createElement("div"); area.className = "dg-area"; area.style.height = height + "px";
  wrap.appendChild(area); parent.appendChild(wrap);
  const dg = dv.digestionDiagnostic(recs, state.manifest.ranks, state.manifest.rank_labels);
  if (!dg.levels.length) { area.innerHTML = `<div class="empty">${t("noRecords")}</div>`; return; }
  const cats = dg.cats;
  const y = dg.levels.map(l => l);   // "0 pristine", "1 affected", ...
  const traces = cats.map((c, ci) => ({
    type: "bar", orientation: "h",
    name: c === "Unresolved" ? t("unresolved") : c, y,
    x: dg.data.map(L => { const b = L.byRank.find(z => z.cat === c); return dgmode === "weight" ? b.pW : b.pRec; }),
    marker: { color: ci < cats.length - 1 ? dv.RANK_RAMP[Math.min(ci, 6)] : "#999999" },
    hovertemplate: `%{y} | ${c === "Unresolved" ? t("unresolved") : c}: %{x:.1f}%<extra></extra>`
  }));
  requestAnimationFrame(() => {
    if (!area.isConnected) return;
    Plotly.newPlot(area, traces, {
      barmode: "stack", margin: { t: 10, l: 90, r: 10, b: 44 }, height,
      xaxis: { title: dgmode === "weight" ? t("dgWeight") : t("dgRecords"), range: [0, 100], ticksuffix: "%" },
      yaxis: { automargin: true, autorange: "reversed" }, showlegend: showlegend !== false, legend: { orientation: "h", traceorder: "normal" },
      paper_bgcolor: "rgba(0,0,0,0)"
    }, pconf(`${state.meta.slug}_digestion`));
  });
}

function renderDigestion() {
  const host = $("digestion"); host.innerHTML = "";
  const dgmode = (document.querySelector('input[name="dgmode"]:checked') || {}).value || "records";
  const facet = $("dgFacet") ? $("dgFacet").value : "__none";
  // guard: nothing to show at all
  const dgAll = dv.digestionDiagnostic(state.records, state.manifest.ranks, state.manifest.rank_labels);
  if (!dgAll.levels.length) { host.classList.remove("grid-mode"); host.innerHTML = `<div class="empty">${t("noRecords")}</div>`; return; }

  if (facet === "__none" || facet === "") {
    host.classList.remove("grid-mode");
    drawDigestionInto(host, state.records, null, dgmode, 520, true);   // single chart, panel look
  } else {
    // one diagnostic per level of the chosen covariate (no cross), laid out as
    // small multiples so digestion bias can be compared across the covariate.
    host.classList.add("grid-mode");
    const lv = dv.levelsOf(state.records, facet);
    const g = document.createElement("div"); g.className = "plot-grid";
    g.style.gridTemplateColumns = `repeat(${Math.min(lv.length, 2)}, minmax(0,1fr))`;
    host.appendChild(g);
    lv.forEach(l => {
      const sub = state.records.filter(r => dv.fillNA(r[facet]) === l);
      drawDigestionInto(g, sub, `${facet}: ${l} (n=${dv.countStomachs(sub)})`, dgmode, 430, true);
    });
  }
}

/* ---------- food web (predator × prey-class) ----------------------------- */
// Precomputed food web written by the exporter: predator x taxon per rank. The
// tab uses it when present (instant, no raw records fetched) and falls back to
// loading every predator otherwise.
async function loadFoodweb() {
  if (state.fwData !== undefined) return state.fwData;
  try {
    const fw = await (await fetch("data/foodweb.json")).json();
    const labels = [];
    fw.predators.forEach(p => Object.values(p.ranks || {}).forEach(arr => arr.forEach(r => labels.push(r.t))));
    state.fwPalette = Object.assign(dv.buildPaletteFromLabels(labels), labelPalette());
    state.fwData = fw;
  } catch (e) { state.fwData = null; }
  return state.fwData;
}

function foodwebMatrixPre(fw, rankLabel, cov, level) {
  const classSet = new Set();
  const split = cov && cov !== "__none";
  const rows = fw.predators.map(p => {
    const src = split ? (p.byCov && p.byCov[cov] && p.byCov[cov][level]) : p.ranks;
    const arr = (src && src[rankLabel]) || [];
    const cells = {};
    arr.forEach(r => { cells[r.t] = { item: r.item, occ: r.occ, w: r.w, num: r.num, pctOcc: r.pOcc, pctW: r.pW, pctNum: r.pNum }; classSet.add(r.t); });
    return { slug: p.slug, name: p.name, name_fr: p.name_fr, cells };
  }).filter(r => Object.keys(r.cells).length);   // drop predators absent at this level
  return { classes: [...classSet].sort(), rows };
}

// label -> colour from the DietView id-keyed palette (first node with that label)
function labelPalette() {
  const out = {}, P = state.manifest.palette || {};
  Object.keys(P).forEach(id => { const l = id.split("|").pop(); if (!(l in out)) out[l] = P[id]; });
  Object.keys(out).forEach(l => { if (dv.isGap(l)) out[l] = dv.GAP_COLOR; });
  return out;
}

async function loadAllByPredator() {
  if (state.fwCache) return state.fwCache;
  const out = [];
  for (const p of state.manifest.predators) {
    const pay = await (await fetch(`data/predators/${p.slug}.json`)).json();
    out.push({ slug: p.slug, name: p.name, name_fr: p.name_fr, records: dv.decodeRows(pay) });
  }
  state.fwCache = out;
  state.fwPalette = dv.buildPalette(out.flatMap(p => p.records), state.manifest.ranks);
  return out;
}

// Aggregate every predator at one rank: raw items/occ/weight/number per taxon,
// plus each predator's within-rank share (NA included in the denominator, as in
// the diet table). NA taxa are dropped from the web itself.
function foodwebMatrix(perPred, rankIdx) {
  const classSet = new Set();
  const rows = perPred.map(p => {
    const nodes = dv.buildTree(p.records, state.manifest.ranks).filter(n => n.rank === rankIdx);
    let tOcc = 0, tW = 0, tNum = 0;
    nodes.forEach(n => { tOcc += n.occ; tW += n.w; tNum += n.num; });
    const cells = {};
    nodes.forEach(n => {
      if (n.label === "NA") return;
      if (!cells[n.label]) cells[n.label] = { item: 0, occ: 0, w: 0, num: 0 };
      const c = cells[n.label]; c.item += n.item; c.occ += n.occ; c.w += n.w; c.num += n.num;
      classSet.add(n.label);
    });
    Object.values(cells).forEach(c => {
      c.pctOcc = tOcc > 0 ? 100 * c.occ / tOcc : null;
      c.pctW   = tW  > 0 ? 100 * c.w  / tW  : null;
      c.pctNum = tNum > 0 ? 100 * c.num / tNum : null;
    });
    return { slug: p.slug, name: p.name, name_fr: p.name_fr, cells };
  });
  return { classes: [...classSet].sort(), rows };
}

const fwPct = (c, mode) => mode === "weight" ? c.pctW : mode === "number" ? c.pctNum : mode === "count" ? c.item : c.pctOcc;
const fwMag = (c, mode) => mode === "weight" ? c.w   : mode === "number" ? c.num   : mode === "count" ? c.item : c.occ;

// Seriate: order columns by total magnitude, then order rows by their centroid
// over those columns, so predators with similar diets end up next to each other
// and the matrix shows a clear structure instead of an arbitrary A-Z grid.
function orderFoodweb(M, mode) {
  const classes = M.classes;
  const colTot = classes.map(c => M.rows.reduce((s, r) => s + (r.cells[c] ? fwMag(r.cells[c], mode) : 0), 0));
  const orderedClasses = classes.map((_, i) => i).sort((a, b) => colTot[b] - colTot[a]).map(i => classes[i]);
  const score = M.rows.map(r => {
    let num = 0, den = 0;
    orderedClasses.forEach((c, pos) => { const v = r.cells[c] ? (fwPct(r.cells[c], mode) || 0) : 0; num += pos * v; den += v; });
    return den > 0 ? num / den : 1e9;                 // empty predators sink to the end
  });
  const orderedRows = M.rows.map((_, i) => i).sort((a, b) => score[a] - score[b]).map(i => M.rows[i]);
  return { classes: orderedClasses, rows: orderedRows };
}

const FW_FIG_TITLE = { heatmap:"figHeatmap", sankey:"figSankey", force:"figForce",
  bipartite:"figBipartite", circular:"figCircular", bubble:"figBubble" };

// Fill the Split-by-covariate menu from the precomputed global levels, then the
// dependent Level menu; the Level control hides when no covariate is chosen.
function populateFwCov(fw) {
  const cs = $("fwCov"); if (!cs) return;
  const cov = (fw && fw.covLevels) || {};
  const prev = cs.value;
  cs.innerHTML = "";
  [["__none", t("none")], ...Object.keys(cov).map(c => [c, c])].forEach(([v, lab]) => {
    const o = document.createElement("option"); o.value = v; o.textContent = lab; cs.appendChild(o);
  });
  const want = state.fwInit && state.fwInit.cov;
  cs.value = (want && [...cs.options].some(o => o.value === want)) ? want
           : ([...cs.options].some(o => o.value === prev) ? prev : "__none");
  populateFwLevel(fw);
}
function populateFwLevel(fw) {
  const cs = $("fwCov"), ls = $("fwLevel"), box = $("fwLevelBox");
  if (!cs || !ls) return;
  const cov = cs.value, levels = (fw && fw.covLevels && fw.covLevels[cov]) || [];
  const split = cov && cov !== "__none";
  if (box) box.hidden = !split;
  const prev = ls.value;
  ls.innerHTML = "";
  levels.forEach(l => { const o = document.createElement("option"); o.value = l; o.textContent = l; ls.appendChild(o); });
  const wantL = state.fwInit && state.fwInit.level;
  ls.value = (wantL && levels.includes(wantL)) ? wantL : (levels.includes(prev) ? prev : (levels[0] || ""));
  if (state.fwInit) state.fwInit = null;               // consume the hash-provided selection once
}

async function renderFoodweb() {
  const host = $("foodweb"); host.innerHTML = `<div class="empty">${t("loading")}</div>`;
  const rankLabel = $("fwRank") ? $("fwRank").value : state.manifest.rank_labels[Math.min(2, state.manifest.rank_labels.length - 1)];
  const rankIdx = state.manifest.rank_labels.indexOf(rankLabel);
  const mode = (document.querySelector('input[name="fwmode"]:checked') || {}).value || "occurrence";
  const thresh = $("fwThresh") ? +$("fwThresh").value : 0;
  const fig = $("fwFig") ? $("fwFig").value : "heatmap";
  const fw = await loadFoodweb();
  if (fw) populateFwCov(fw);                            // menus depend on loaded data
  const cov = $("fwCov") ? $("fwCov").value : "__none";
  const level = $("fwLevel") ? $("fwLevel").value : "";
  let M0;
  if (fw) M0 = foodwebMatrixPre(fw, rankLabel, cov, level);   // fast path: precomputed
  else M0 = foodwebMatrix(await loadAllByPredator(), rankIdx);   // fallback: load all
  if (state.view !== "foodweb") return;               // view changed while loading
  if (!M0.classes.length) { host.innerHTML = `<div class="empty">${t("noRecords")}</div>`; return; }
  let M = orderFoodweb(M0, mode);
  const topN = $("fwTopN") ? +$("fwTopN").value : 0;   // keep the N biggest predators
  if (topN > 0 && M.rows.length > topN) {
    const magOf = r => M.classes.reduce((s, c) => s + (r.cells[c] ? fwMag(r.cells[c], mode) : 0), 0);
    const keep = new Set([...M.rows].sort((a, b) => magOf(b) - magOf(a)).slice(0, topN).map(r => r.slug));
    M = { classes: M.classes, rows: M.rows.filter(r => keep.has(r.slug)) };
  }
  const covTag = (cov && cov !== "__none") ? ` · ${cov}: ${level}` : "";
  host.innerHTML =
    `<div class="fw-head"><h3>${t(FW_FIG_TITLE[fig] || "figHeatmap")} <span class="fw-sub">(${rankLabel}${covTag})</span></h3><button class="btn" id="fwCsvBtn">${t("fwEdgeCSV")}</button></div>` +
    `<div class="plot-card"><div id="fwArea" class="fw-area"></div></div>`;
  const area = $("fwArea");
  if (fig === "heatmap") drawFwHeatmap(area, M, mode);
  else if (fig === "sankey") drawFwSankey(area, M, mode, thresh);
  else if (fig === "bubble") drawFwBubble(area, M, mode, thresh);
  else drawFwNetwork(area, M, mode, thresh, fig);     // force | bipartite | circular
  $("fwCsvBtn").addEventListener("click", () => downloadFwCSV(M, rankLabel));
  renderRCode();
}

function fwName(r) { return (state.lang === "fr" && r.name_fr) ? r.name_fr : r.name; }

function drawFwHeatmap(area, M, mode) {
  const yn = M.rows.map(fwName);
  const pct = mode !== "count";
  const z = M.rows.map(r => M.classes.map(c => r.cells[c] ? fwPct(r.cells[c], mode) : null));
  // cell labels: round, but blank out nulls and tiny values so the grid stays legible
  const text = z.map(row => row.map(v => (v == null || v < 1) ? "" : String(Math.round(v))));
  area.style.height = Math.max(320, 24 * M.rows.length + 140) + "px";
  requestAnimationFrame(() => {
    if (!area.isConnected) return;
    Plotly.newPlot(area, [{
      type: "heatmap", x: M.classes.map(dispLabel), y: yn, z, xgap: 1, ygap: 1,
      colorscale: "YlGnBu", reversescale: true, zmin: 0, hoverongaps: false,
      text, texttemplate: "%{text}", textfont: { size: 9 },
      colorbar: { title: pct ? "%" : "items", thickness: 12 },
      hovertemplate: `%{y} | %{x}: %{z:.1f}${pct ? "%" : ""}<extra></extra>`
    }], {
      margin: { t: 8, l: 180, r: 10, b: 130 },
      xaxis: { title: { text: `${t("fwAxPrey")} (${$("fwRank") ? $("fwRank").value : ""})`, font: { size: 12 } }, tickangle: -40, automargin: true },
      yaxis: { title: { text: t("fwAxPred"), font: { size: 12 } }, automargin: true, autorange: "reversed" },   // best-scoring predator on top
      paper_bgcolor: "rgba(0,0,0,0)"
    }, pconf("foodweb_matrix"));
  });
}

function hexToRgba(hex, a) {
  const h = String(hex).replace("#", "");
  const n = h.length === 3 ? h.split("").map(x => x + x).join("") : h;
  const r = parseInt(n.slice(0, 2), 16), g = parseInt(n.slice(2, 4), 16), b = parseInt(n.slice(4, 6), 16);
  return `rgba(${r},${g},${b},${a})`;
}

function drawFwSankey(area, M, mode, thresh) {
  const P = M.rows.length;
  const labels = M.rows.map(fwName).concat(M.classes.map(dispLabel));
  const classColor = M.classes.map(c => (state.fwPalette && state.fwPalette[c]) || "#4292c6");
  const nodeColors = M.rows.map(() => "#94a3b8").concat(classColor);
  const source = [], target = [], value = [], linkColor = [];
  M.rows.forEach((r, i) => M.classes.forEach((c, j) => {
    const cell = r.cells[c]; if (!cell) return;
    // threshold on each predator's within-rank share (skip for the items mode)
    if (thresh > 0 && mode !== "count" && (fwPct(cell, mode) || 0) < thresh) return;
    const v = fwMag(cell, mode); if (v > 0) {
      source.push(i); target.push(P + j); value.push(v);
      linkColor.push(hexToRgba(classColor[j], 0.45));   // colour the flow by prey class
    }
  }));
  area.style.height = Math.max(500, 18 * P + 200) + "px";
  requestAnimationFrame(() => {
    if (!area.isConnected) return;
    Plotly.newPlot(area, [{
      type: "sankey", orientation: "h", arrangement: "snap",
      node: { label: labels, color: nodeColors, pad: 8, thickness: 12, line: { width: 0.5, color: "#cbd5e1" } },
      link: { source, target, value, color: linkColor }
    }], { margin: { t: 26, l: 10, r: 10, b: 10 }, font: { size: 10 }, paper_bgcolor: "rgba(0,0,0,0)",
      annotations: [
        { x: 0, y: 1.03, xref: "paper", yref: "paper", xanchor: "left", showarrow: false, text: `◀ ${t("fwSankeyPred")}`, font: { size: 12, color: "#475569" } },
        { x: 1, y: 1.03, xref: "paper", yref: "paper", xanchor: "right", showarrow: false, text: `${t("fwSankeyPrey")} ▶`, font: { size: 12, color: "#475569" } }
      ] },
    pconf("foodweb_sankey"));
  });
}

/* ---- edges shared by the network / bubble figures ------------------------ */
function fwEdges(M, mode, thresh) {
  const es = [];
  M.rows.forEach((r, i) => M.classes.forEach((c, j) => {
    const cell = r.cells[c]; if (!cell) return;
    const pct = fwPct(cell, mode) || 0;
    if (thresh > 0 && mode !== "count" && pct < thresh) return;
    const mag = fwMag(cell, mode); if (mag > 0) es.push({ i, j, pct, mag });
  }));
  return es;
}

// Compact Fruchterman-Reingold spring layout (deterministic: circular start).
function forceLayout(P, C, edges, iters) {
  const n = P + C;
  const pos = Array.from({ length: n }, (_, i) => ({ x: Math.cos(2 * Math.PI * i / n), y: Math.sin(2 * Math.PI * i / n) }));
  const k = 1 / Math.sqrt(n); let temp = 0.12;
  for (let it = 0; it < iters; it++) {
    const disp = pos.map(() => ({ x: 0, y: 0 }));
    for (let a = 0; a < n; a++) for (let b = a + 1; b < n; b++) {
      let dx = pos[a].x - pos[b].x, dy = pos[a].y - pos[b].y, d = Math.hypot(dx, dy) || 1e-4;
      const rep = k * k / d, ux = dx / d, uy = dy / d;
      disp[a].x += ux * rep; disp[a].y += uy * rep; disp[b].x -= ux * rep; disp[b].y -= uy * rep;
    }
    edges.forEach(e => {
      const a = e.i, b = P + e.j;
      let dx = pos[a].x - pos[b].x, dy = pos[a].y - pos[b].y, d = Math.hypot(dx, dy) || 1e-4;
      const att = d * d / k * (0.15 + e.pct / 120), ux = dx / d, uy = dy / d;   // heavier links pull more
      disp[a].x -= ux * att; disp[a].y -= uy * att; disp[b].x += ux * att; disp[b].y += uy * att;
    });
    for (let i = 0; i < n; i++) {
      const dl = Math.hypot(disp[i].x, disp[i].y) || 1e-4, mv = Math.min(dl, temp);
      pos[i].x += disp[i].x / dl * mv; pos[i].y += disp[i].y / dl * mv;
    }
    temp *= 0.985;
  }
  return pos;
}

// Node-link figures: force / bipartite / circular. Edges are curved path shapes,
// nodes a scatter trace (predators grey squares, prey coloured circles sized by
// total importance).
function drawFwNetwork(area, M, mode, thresh, kind) {
  const P = M.rows.length, C = M.classes.length;
  const edges = fwEdges(M, mode, thresh);
  const classColor = M.classes.map(c => (state.fwPalette && state.fwPalette[c]) || "#4292c6");
  let pos;
  if (kind === "bipartite") {
    pos = [];
    for (let i = 0; i < P; i++) pos.push({ x: 0, y: P > 1 ? 1 - i / (P - 1) : 0.5 });
    for (let j = 0; j < C; j++) pos.push({ x: 1, y: C > 1 ? 1 - j / (C - 1) : 0.5 });
  } else if (kind === "circular") {
    pos = [];
    for (let i = 0; i < P; i++) { const a = Math.PI * (1 - i / Math.max(1, P - 1)); pos.push({ x: Math.cos(a), y: Math.sin(a) }); }
    for (let j = 0; j < C; j++) { const a = Math.PI + Math.PI * (j / Math.max(1, C - 1)); pos.push({ x: Math.cos(a), y: Math.sin(a) }); }
  } else {
    pos = forceLayout(P, C, edges, 300);
  }
  const rad = kind === "bipartite" ? 0.14 : (kind === "circular" ? 0.12 : 0);
  const shapes = edges.map(e => {
    const a = pos[e.i], b = pos[P + e.j];
    const mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2;
    const dx = b.x - a.x, dy = b.y - a.y, L = Math.hypot(dx, dy) || 1e-4;
    const cx = mx - dy / L * L * rad, cy = my + dx / L * L * rad;   // perpendicular control point
    return { type: "path", layer: "below",
      path: `M ${a.x} ${a.y} Q ${cx} ${cy} ${b.x} ${b.y}`,
      line: { width: Math.max(0.4, e.pct / 8), color: hexToRgba(classColor[e.j], 0.4) } };
  });
  const clsTot = M.classes.map(c => M.rows.reduce((s, r) => s + (r.cells[c] ? fwMag(r.cells[c], mode) : 0), 0));
  const maxTot = Math.max(1, ...clsTot);
  const xs = [], ys = [], txt = [], col = [], sym = [], siz = [], tpos = [];
  for (let i = 0; i < P; i++) { xs.push(pos[i].x); ys.push(pos[i].y); txt.push(fwName(M.rows[i])); col.push("#64748b"); sym.push("square"); siz.push(10); tpos.push(kind === "bipartite" ? "middle left" : "top center"); }
  for (let j = 0; j < C; j++) { xs.push(pos[P + j].x); ys.push(pos[P + j].y); txt.push(dispLabel(M.classes[j])); col.push(classColor[j]); sym.push("circle"); siz.push(14 + 26 * clsTot[j] / maxTot); tpos.push(kind === "bipartite" ? "middle right" : "bottom center"); }
  const equal = kind !== "bipartite";
  let xr, yr;
  if (kind === "bipartite") { xr = [-0.6, 1.5]; yr = [-0.1, 1.1]; }
  else {                                              // fit a square window to the nodes
    const pxs = pos.map(p => p.x), pys = pos.map(p => p.y);
    const cx = (Math.min(...pxs) + Math.max(...pxs)) / 2, cy = (Math.min(...pys) + Math.max(...pys)) / 2;
    const half = Math.max(Math.max(...pxs) - Math.min(...pxs), Math.max(...pys) - Math.min(...pys)) / 2 * 1.25 + 0.15;
    xr = [cx - half, cx + half]; yr = [cy - half, cy + half];
  }
  area.style.height = kind === "bipartite" ? Math.max(520, 20 * P + 120) + "px" : "700px";
  // Say which is which: for bipartite, label the two columns; otherwise a small
  // legend (grey square = predator, coloured circle = prey).
  const annotations = kind === "bipartite"
    ? [ { x: 0, y: 1.06, xref: "paper", yref: "paper", xanchor: "left", showarrow: false, text: t("fwAxPred"), font: { size: 12, color: "#475569" } },
        { x: 1, y: 1.06, xref: "paper", yref: "paper", xanchor: "right", showarrow: false, text: t("fwAxPrey"), font: { size: 12, color: "#475569" } } ]
    : [ { x: 0.5, y: 1.04, xref: "paper", yref: "paper", xanchor: "center", showarrow: false,
          text: `■ ${t("fwAxPred")}   <span style="color:#4292c6">●</span> ${t("fwAxPrey")}`, font: { size: 12, color: "#475569" } } ];
  requestAnimationFrame(() => {
    if (!area.isConnected) return;
    Plotly.newPlot(area, [{
      type: "scatter", mode: "markers+text", x: xs, y: ys, text: txt,
      textposition: tpos, textfont: { size: 8 }, cliponaxis: false,
      marker: { color: col, symbol: sym, size: siz, line: { width: 1, color: "#fff" } },
      hovertemplate: "%{text}<extra></extra>"
    }], {
      margin: { t: 28, l: 10, r: 10, b: 10 }, shapes, showlegend: false, annotations,
      xaxis: { visible: false, range: xr },
      yaxis: { visible: false, scaleanchor: equal ? "x" : undefined, range: yr },
      paper_bgcolor: "rgba(0,0,0,0)"
    }, pconf("foodweb_network"));
  });
}

// Bubble incidence matrix: predators x prey, dot size = within-rank share.
function drawFwBubble(area, M, mode, thresh) {
  const classColor = M.classes.map(c => (state.fwPalette && state.fwPalette[c]) || "#4292c6");
  const pct = mode !== "count";
  const xs = [], ys = [], siz = [], col = [], txt = [];
  M.rows.forEach(r => M.classes.forEach((c, j) => {
    const cell = r.cells[c]; if (!cell) return;
    const v = fwPct(cell, mode) || 0;
    if (v < Math.max(1, thresh)) return;
    xs.push(dispLabel(c)); ys.push(fwName(r)); siz.push(Math.sqrt(v) * 6 + 3); col.push(classColor[j]);
    txt.push(`${fwName(r)} | ${dispLabel(c)}: ${v.toFixed(1)}${pct ? "%" : ""}`);
  }));
  area.style.height = Math.max(320, 22 * M.rows.length + 150) + "px";
  requestAnimationFrame(() => {
    if (!area.isConnected) return;
    Plotly.newPlot(area, [{
      type: "scatter", mode: "markers", x: xs, y: ys, text: txt,
      marker: { size: siz, color: col, opacity: 0.75, line: { width: 1, color: "#fff" } },
      hovertemplate: "%{text}<extra></extra>"
    }], {
      margin: { t: 10, l: 180, r: 10, b: 130 },
      xaxis: { title: { text: `${t("fwAxPrey")} (${$("fwRank") ? $("fwRank").value : ""})`, font: { size: 12 } }, type: "category", categoryorder: "array", categoryarray: M.classes.map(dispLabel), tickangle: -40, automargin: true },
      yaxis: { title: { text: t("fwAxPred"), font: { size: 12 } }, type: "category", automargin: true, autorange: "reversed" },
      showlegend: false, paper_bgcolor: "rgba(0,0,0,0)"
    }, pconf("foodweb_bubble"));
  });
}

function downloadFwCSV(M, rankLabel) {
  const hasCount = !!state.manifest.has_count;
  const head = ["predator", "rank", "prey_taxon", "distinct_items", "occurrences",
    "pct_occ_within_predator", "weight", "pct_weight_within_predator"]
    .concat(hasCount ? ["number", "pct_number_within_predator"] : []);
  const lines = [head.join(",")];
  M.rows.forEach(r => M.classes.forEach(c => {
    const cell = r.cells[c]; if (!cell) return;
    const row = [`"${String(r.name).replace(/"/g, '""')}"`, rankLabel, `"${String(c).replace(/"/g, '""')}"`,
      cell.item, cell.occ, cell.pctOcc == null ? "" : cell.pctOcc.toFixed(2),
      cell.w.toFixed(2), cell.pctW == null ? "" : cell.pctW.toFixed(2)];
    if (hasCount) row.push(cell.num, cell.pctNum == null ? "" : cell.pctNum.toFixed(2));
    lines.push(row.join(","));
  }));
  const blob = new Blob([lines.join("\n")], { type: "text/csv;charset=utf-8" });
  const a = document.createElement("a"); a.href = URL.createObjectURL(blob);
  const cv = $("fwCov") && $("fwCov").value !== "__none" ? `_${$("fwCov").value}-${$("fwLevel") ? $("fwLevel").value : ""}` : "";
  a.download = `dietview_foodweb_${rankLabel}${cv}.csv`.replace(/[^\w.\-]+/g, "_"); a.click(); URL.revokeObjectURL(a.href);
}

/* ---------- i18n apply, about, hash -------------------------------------- */
function applyI18n() {
  document.documentElement.lang = state.lang;
  { const m = state.manifest || {}, ttl = (state.lang === "fr" && m.title_fr) ? m.title_fr : (m.title || "DietView");
    $("appTitle").textContent = ttl; document.title = ttl; }
  document.querySelectorAll("[data-i]").forEach(el => { const k = el.getAttribute("data-i"); el.textContent = t(k); });
  populatePredators();
  populateFwFig();
  buildIdCard();
  if (state.view === "home") renderHome();
  else if (state.view === "foodweb") renderFoodweb();
  else if (state.view === "learn") renderLearn($("learn"), learnCtx());
  renderRCode();
}

function populateFwFig() {
  const s = $("fwFig"); if (!s) return; const prev = s.value || "heatmap";
  const opts = [["heatmap","figHeatmap"],["sankey","figSankey"],["force","figForce"],
    ["bipartite","figBipartite"],["circular","figCircular"],["bubble","figBubble"]];
  s.innerHTML = "";
  opts.forEach(([v,k]) => { const o = document.createElement("option"); o.value = v; o.textContent = t(k); s.appendChild(o); });
  s.value = opts.some(o => o[0] === prev) ? prev : "heatmap";

  const tn = $("fwTopN");
  if (tn) {
    const prevN = tn.value || "0";
    tn.innerHTML = "";
    [["0", t("fwAll")], ["10","10"], ["20","20"], ["30","30"]].forEach(([v,lab]) => {
      const o = document.createElement("option"); o.value = v; o.textContent = lab; tn.appendChild(o);
    });
    tn.value = ["0","10","20","30"].includes(prevN) ? prevN : "0";
  }
}

function updateHash() {
  const p = new URLSearchParams();
  p.set("p", $("predator").value); p.set("m", mode());
  p.set("f", $("facet").value); p.set("x", $("cross").value);
  p.set("r", $("rank").value); p.set("v", state.view); p.set("l", state.lang);
  if ($("dgFacet")) p.set("df", $("dgFacet").value);
  if ($("fwRank")) p.set("fk", $("fwRank").value);
  p.set("fm", (document.querySelector('input[name="fwmode"]:checked') || {}).value || "occurrence");
  if ($("fwThresh")) p.set("ft", $("fwThresh").value);
  if ($("fwFig")) p.set("fg", $("fwFig").value);
  if ($("fwTopN")) p.set("fn", $("fwTopN").value);
  if ($("fwCov") && $("fwCov").value !== "__none") { p.set("fc", $("fwCov").value); if ($("fwLevel")) p.set("fl", $("fwLevel").value); }
  history.replaceState(null, "", "#" + p.toString());
}
function readHash() {
  const h = location.hash.replace(/^#/, ""); const p = new URLSearchParams(h);
  return { p:p.get("p"), m:p.get("m"), f:p.get("f"), x:p.get("x"), r:p.get("r"), v:p.get("v"), l:p.get("l"), df:p.get("df"), fk:p.get("fk"), fm:p.get("fm"), ft:p.get("ft"), fg:p.get("fg"), fn:p.get("fn"), fc:p.get("fc"), fl:p.get("fl") };
}

function setStatus(msg) { $("status").textContent = msg; }
window.addEventListener("DOMContentLoaded", boot);
