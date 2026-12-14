# DietView

<div class="dv-home">

<div class="dv-ocean-strip" role="img" aria-label="Illustration of Atlantic cod and a school of forage fish"></div>

<section class="dv-welcome">

<h2>Predator diet analysis in R</h2>

<p class="dv-lead">Use DietView to summarise what predators eat, compare diets and see how often prey could be identified to species, genus or another rank.</p>

<div class="dv-navlinks">
<a class="btn btn-primary" href="articles/getting-started.html">Get started</a>
<a class="dv-plain-link" href="articles/stomach-content-case-studies.html">Case studies</a>
<a class="dv-plain-link" href="#explore-diets">Dashboards</a>
<a class="dv-plain-link" href="articles/training.html">Training</a>
</div>

<pre><code>pak::pak("SostheneA/DietView@DietView_dev")</code></pre>

</section>

<section class="dv-home-section">

<h2>Work with your data</h2>

<p>Work with stomach contents, prey remains, assigned DNA reads or diet proportions estimated by a mixing model. The case studies show which measures each input supports.</p>

<p><a href="articles/stomach-content-case-studies.html">Browse the six case studies</a> · <a href="articles/reporting-by-data-type.html">Compare measures by data type</a></p>

<h3>A typical analysis in R</h3>

<ol class="dv-workflow-list">
<li><strong>Prepare</strong> · <a href="reference/dv_spec.html"><code>dv_spec()</code></a> and <a href="reference/dv_prepare.html"><code>dv_prepare()</code></a></li>
<li><strong>Summarise</strong> · <a href="reference/dv_composition.html"><code>dv_composition()</code></a> and <a href="reference/dv_diversity.html"><code>dv_diversity()</code></a></li>
<li><strong>Compare</strong> · <a href="reference/dv_overlap.html"><code>dv_overlap()</code></a> and <a href="reference/dv_network_metrics.html"><code>dv_network_metrics()</code></a></li>
<li><strong>Share</strong> · <a href="reference/dv_sunburst.html"><code>dv_sunburst()</code></a> and <a href="reference/dv_export_dashboard.html"><code>dv_export_dashboard()</code></a></li>
</ol>

</section>

<section class="dv-home-section" id="explore-diets">

<h2>Explore diets interactively</h2>

<p>Explore five predators from the southern Gulf of St. Lawrence in the <a href="cadi-explorer/index.html">CADI Explorer</a> or the <a href="cadi-explorer-package/index.html">DietView dashboard</a>.</p>

<p><a href="case-study-dashboards/hardparts.html">Prey remains</a> · <a href="case-study-dashboards/dna.html">DNA detections</a> · <a href="case-study-dashboards/isotopes.html">Stable isotopes</a> · <a href="case-study-dashboards/fatty-acids.html">Fatty acids</a></p>

</section>

<section class="dv-home-section">

<h2>Training and citation</h2>

<p>Work through the <a href="https://sosthenea.github.io/DietView-training-2026/">hands-on training course</a>, check the <a href="articles/stomach-content-validation.html">ICES numerical benchmark</a> or read about <a href="articles/science.html">scientific scope and validation</a>.</p>

<p>Related tools: <a href="https://brianstock.github.io/MixSIAR/">MixSIAR · model estimates</a> · <a href="https://cran.r-project.org/package=QFASA">QFASA · fatty-acid estimates</a> · <a href="https://cran.r-project.org/package=vegan">vegan · multivariate ecology</a> · <a href="https://cran.r-project.org/package=dietr">dietr · diet-analysis tools</a> · <a href="https://www.marinespecies.org/">WoRMS · marine taxonomy</a> · <a href="https://www.gbif.org/">GBIF · taxonomic backbone</a></p>

<p><a href="authors.html#citation">Cite DietView</a> · <a href="https://github.com/SostheneA/DietView">Source code</a> · <a href="https://github.com/SostheneA/DietView/issues">Report an issue</a></p>

</section>

</div>
