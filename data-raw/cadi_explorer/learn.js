// The CADI explorer has no tutorial tab; the tutorial is the DietView article
// "Rebuilding the CADI diet explorer". This stub keeps app.js's import working.
export function renderLearn(el, ctx) {
  const fr = ctx && ctx.lang === "fr", url = ctx && ctx.manifest && ctx.manifest.learn_url;
  el.innerHTML = url ? `<p><a href="${url}">${fr ? "Lire l'article DietView" : "Read the DietView article"}</a></p>` : "";
}
