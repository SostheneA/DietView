# DietView

<div class="dv-portal">

<section class="dv-hero">
<div class="dv-hero-text">
<p class="dv-eyebrow">OPEN-SOURCE R PACKAGE · DEVELOPMENT VERSION</p>
<h2>Describe and compare<br>predator diets.</h2>
<p>DietView brings diet records into a common R workflow for summarising prey composition, comparing diets and exploring taxonomic resolution.</p>
<div class="dv-actions"><a class="dv-btn dv-btn-primary" href="articles/getting-started.html">Get started</a><a class="dv-btn" href="articles/stomach-content-case-studies.html">Explore case studies →</a></div>
<p class="dv-install">`pak::pak("SostheneA/DietView@DietView_dev")`</p>
<p class="dv-hero-note">DietView 0.1.0.9000 · MIT license · R</p>
</div>
<div class="dv-hero-graphic"><img src="portal/dietview-workflow.svg" alt="Diet data landscape: stomach contents, prey remains, DNA and model-estimated contributions converge on a common analytical table, then descriptive indicators and figures."></div>
</section>

<section class="dv-section">
<p class="dv-eyebrow">01 / THE DATA LANDSCAPE</p>
<h2>What kind of diet data do you have?</h2>
<p>Start after observation, taxonomic assignment or model estimation. DietView does not perform molecular sequence identification or fit isotope and fatty-acid mixing models.</p>
<div class="dv-portal-grid">
<a class="dv-tile dv-type-direct" href="articles/stomach-content-analysis.html"><span class="dv-tag">DIRECT OBSERVATIONS</span><strong>Stomach contents</strong><span>Mass, count, volume and occurrence.</span></a>
<a class="dv-tile dv-type-direct" href="articles/case-study-hardparts-real.html"><span class="dv-tag">DIRECT OBSERVATIONS</span><strong>Prey remains</strong><span>Scats, pellets and recovered material.</span></a>
<a class="dv-tile dv-type-dna" href="articles/case-study-dna-seals.html"><span class="dv-tag">MOLECULAR DETECTIONS</span><strong>DNA metabarcoding</strong><span>Reads, relative read abundance and detections.</span></a>
<a class="dv-tile dv-type-est" href="articles/case-study-isotopes.html"><span class="dv-tag">ESTIMATED CONTRIBUTIONS</span><strong>Stable isotopes</strong><span>Post-model composition, not observed occurrence.</span></a>
<a class="dv-tile dv-type-est" href="articles/case-study-fatty-acids.html"><span class="dv-tag">ESTIMATED CONTRIBUTIONS</span><strong>Fatty acids</strong><span>QFASA and other estimated source proportions.</span></a>
<a class="dv-tile dv-type-dna" href="articles/case-study-redfish-methods.html"><span class="dv-tag">COMPLEMENTARY METHODS</span><strong>Multi-method studies</strong><span>Paired comparisons, shared taxonomic resolution.</span></a>
</div>
<p><a href="articles/reporting-by-data-type.html">See the complete metric compatibility guide →</a></p>
</section>

<section class="dv-section">
<p class="dv-eyebrow">02 / ANALYTICAL WORKFLOW</p>
<h2>A typical DietView analysis</h2>
<div class="dv-step-grid">
<div class="dv-step"><span>01</span><strong>Prepare</strong><code>dv_spec()</code><code>dv_prepare()</code><p>Declare data roles and harmonize classification.</p></div>
<div class="dv-step"><span>02</span><strong>Describe</strong><code>dv_composition()</code><code>dv_diversity()</code><p>Compute compatible descriptive measures.</p></div>
<div class="dv-step"><span>03</span><strong>Compare</strong><code>dv_overlap()</code><code>dv_network_metrics()</code><p>Compare observed or estimated diet patterns.</p></div>
<div class="dv-step"><span>04</span><strong>Share</strong><code>dv_sunburst()</code><code>dv_export_dashboard()</code><p>Produce reproducible figures and interactive reports.</p></div>
</div>
<p><a href="reference/index.html">Browse the function reference →</a></p>
</section>

<section class="dv-section">
<p class="dv-eyebrow">03 / SCIENTIFIC APPLICATIONS</p>
<h2>Six scientific case studies</h2>
<p>Work through examples using published data and model outputs. Each article explains what the results mean and where caution is needed.</p>
<div class="dv-portal-grid">
<a class="dv-tile" href="articles/stomach-content-analysis.html"><span class="dv-tag">01 · SGSL &amp; ICES</span><strong>Stomach Content Analysis</strong><span>Visual and quantitative analysis</span></a>
<a class="dv-tile" href="articles/case-study-hardparts-real.html"><span class="dv-tag">02 · SALISH SEA</span><strong>Morphological Prey Remains</strong><span>Published seal scat identifications</span></a>
<a class="dv-tile" href="articles/case-study-dna-seals.html"><span class="dv-tag">03 · SALISH SEA</span><strong>DNA Metabarcoding</strong><span>Published molecular detections</span></a>
<a class="dv-tile" href="articles/case-study-isotopes.html"><span class="dv-tag">04 · MIXSIAR EXAMPLE</span><strong>Stable Isotope Analysis</strong><span>Regional posterior mean compositions</span></a>
<a class="dv-tile" href="articles/case-study-fatty-acids.html"><span class="dv-tag">05 · QFASA EXAMPLE</span><strong>Fatty Acid Analysis</strong><span>Estimated source contributions</span></a>
<a class="dv-tile" href="articles/case-study-redfish-methods.html"><span class="dv-tag">06 · GULF OF ST. LAWRENCE</span><strong>Multi-method Diet Analysis</strong><span>Paired visual and COI observations</span></a>
</div>
<p><a href="articles/stomach-content-case-studies.html">All case studies and learning resources →</a></p>
</section>

<section class="dv-section">
<p class="dv-eyebrow">04 / INTERACTIVE EXPLORATION</p>
<h2>Explore diets interactively</h2>
<div class="dv-feature"><div><span class="dv-tag">FEATURED EXPLORER</span><h3>Southern Gulf of St. Lawrence</h3><p>Explore five commercial predators through the CADI interface or the package-generated dashboard.</p><div class="dv-actions"><a class="dv-btn dv-btn-primary" href="cadi-explorer/index.html">Open CADI Explorer</a><a class="dv-btn" href="cadi-explorer-package/index.html">Package dashboard</a></div></div><div class="dv-feature-mark" aria-hidden="true">◎</div></div>
<div class="dv-link-grid">
<a href="case-study-dashboards/hardparts.html">Hard-parts dashboard →</a>
<a href="case-study-dashboards/dna.html">DNA dashboard →</a>
<a href="case-study-dashboards/isotopes.html">Isotope estimates dashboard →</a>
<a href="case-study-dashboards/fatty-acids.html">Fatty-acid estimates dashboard →</a>
</div>
</section>

<section class="dv-section">
<p class="dv-eyebrow">05 / LEARN &amp; REPRODUCE</p>
<h2>Learn DietView with real data</h2>
<div class="dv-portal-grid">
<a class="dv-tile" href="articles/getting-started.html"><span class="dv-tag">START HERE</span><strong>First analysis</strong><span>Install, prepare a dataset and create a figure.</span></a>
<a class="dv-tile" href="articles/data-model.html"><span class="dv-tag">FOUNDATIONS</span><strong>Core concepts</strong><span>Sampling units, taxonomy and measurement rules.</span></a>
<a class="dv-tile" href="articles/training.html"><span class="dv-tag">LEARNING PATH</span><strong>Training &amp; resources</strong><span>10-hour core course and optional advanced modules, with slides and exercises.</span></a>
<a class="dv-tile" href="articles/stomach-content-validation.html"><span class="dv-tag">REPRODUCIBILITY</span><strong>Numerical benchmark</strong><span>Independent reference calculations on real ICES data.</span></a>
</div>
<p><a href="https://sosthenea.github.io/DietView-training-2026/">Open the complete DietView course →</a></p>
</section>

<section class="dv-section">
<p class="dv-eyebrow">06 / SCIENTIFIC ECOSYSTEM</p>
<h2>Working with other R packages</h2>
<div class="dv-link-grid">
<a href="https://brianstock.github.io/MixSIAR/">MixSIAR · model estimates</a>
<a href="https://cran.r-project.org/package=QFASA">QFASA · fatty-acid estimates</a>
<a href="https://cran.r-project.org/package=vegan">vegan · multivariate ecology</a>
<a href="https://cran.r-project.org/package=dietr">dietr · diet-analysis tools</a>
<a href="https://www.marinespecies.org/">WoRMS · marine taxonomy</a>
<a href="https://www.gbif.org/">GBIF · taxonomic backbone</a>
</div>
<p>Compatibility describes data interchange or complementary workflows, not endorsement or a requirement to install every tool.</p>
<p><a href="articles/science.html">Scientific scope, validation and citation →</a></p>
</section>

<section class="dv-section dv-final">
<h2>Open science. Reproducible ecological analysis.</h2>
<p>DietView is developed as an open-source R package. Cite the version you used, report your data and analytical decisions, and share feedback.</p>
<div class="dv-actions"><a class="dv-btn dv-btn-primary" href="authors.html#citation">Cite DietView</a><a class="dv-btn" href="https://github.com/SostheneA/DietView">GitHub</a><a class="dv-btn" href="https://github.com/SostheneA/DietView/issues">Report an issue</a></div>
</section>

</div>
